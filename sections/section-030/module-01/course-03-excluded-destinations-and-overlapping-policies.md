---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Excluded Destinations And Overlapping Policies

A policy that sends traffic to the whole internet through a gateway also catches traffic that must stay inside the cluster or on the local network. This part shows how to carve exceptions out of a wide destination with `excludedCIDRs`, and how Cilium decides when more than one policy matches the same Pod and destination.

## A wide destination catches too much

The usual goal is "everything that leaves the cluster uses the gateway". The destination for that is `0.0.0.0/0`. But `0.0.0.0/0` also includes the addresses of the nodes, the Kubernetes API server and other Pods. Traffic to those addresses must not go through a gateway. The field `excludedCIDRs` lists networks that the policy does not apply to, even when they sit inside `destinationCIDRs`.

Look at the addresses in the playground first. You need them to decide what to exclude.

<!-- astrona:playground:renew -->

```sh
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}'
kubectl cluster-info dump | grep -m1 -i 'service-cluster-ip-range'
```

The first command prints the node addresses. The second searches the cluster dump for the Service network. The node addresses and the Pod and Service networks are what the exclusion list must cover.

## Write a wide policy with exclusions

Save this as `egress-policy-wide.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: shuttle-wide
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - 0.0.0.0/0
  excludedCIDRs:
  - 10.244.0.0/16
  - 10.96.0.0/12
  - <NODE_NETWORK>
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
```

Replace `<NODE_NETWORK>` with the network of the node addresses from the first command, in CIDR form. The Pod network is `10.244.0.0/16` in the playground, and the default Service network of a kind cluster is `10.96.0.0/12`. Apply the file after you replace the placeholder:

```sh
kubectl apply -f egress-policy-wide.yaml
```

Then check that the policy exists and read the table of the agent on the node of `shuttle`:

```sh
kubectl get ciliumegressgatewaypolicy shuttle-wide
NODE=$(kubectl -n starfleet get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

The table lists the destination `0.0.0.0/0` for the Pod. The excluded networks do not appear as entries for the gateway, because Cilium handles them as exceptions in the datapath. Traffic to a Service or a Pod keeps its normal path.

## What happens when two policies match

Several policies can select the same Pod. Cilium then compares them by destination. For one Pod and one destination address, the policy with the most specific matching destination CIDR (the longest prefix) wins. A policy with `198.51.100.0/24` wins over a policy with `0.0.0.0/0` for an address in that range, and the wide policy handles all other addresses.

When two policies match the same Pod and have the identical destination CIDR, Cilium does not define a winner for the Pod. Avoid this state: it makes the source address depend on the order in which the agent processed the objects.

```mermaid
flowchart TB
    R["packet from shuttle"] --> M["match destination"]
    M -->|"198.51.100.0/24"| A["policy: partner"]
    M -->|"other address"| B["policy: wide"]
    M -->|"excluded CIDR"| N["normal path"]
```

The diagram shows three outcomes for the same Pod: the specific policy, the wide policy, and no gateway for excluded networks.

## Keep exclusions short and tested

An exclusion that is too small sends cluster traffic to the gateway, and Pod-to-node connections fail. An exclusion that is too large lets traffic leave with the node address. After each change, test one internal destination and one external destination from the Pod, and read the table again. The tests show what the policy does for traffic, which the table alone does not.

## What to remember

`destinationCIDRs` says which destinations use the gateway, and `excludedCIDRs` removes networks from that set. A policy for `0.0.0.0/0` must exclude the Pod network, the Service network and the node network. When several policies match one Pod, the most specific destination wins, and two policies with the same destination for one Pod leave the choice undefined. The next question is how this feature works together with network policy, which also controls egress traffic.

## Common pitfalls

> [!WARNING]
> Forgetting the node network in `excludedCIDRs` breaks traffic from the Pod to its own node, such as to the kubelet. Two policies with the same destination for the same Pod give an unpredictable result. A policy that excludes a network does not block it, it only leaves the traffic on the normal path.
