---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# The Egress Gateway Policy

The policy object connects three choices: which Pods, which destinations and which gateway. This part explains each field, what the datapath does with it, and how to check the result.

## The object

A `CiliumEgressGatewayPolicy` is cluster-scoped, so it has no namespace. Its API group is `cilium.io/v2`.

Save this as `egress-policy.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: starfleet-egress
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - 198.51.100.0/24
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
```

Apply it:

<!-- astrona:playground:renew -->

```sh
kubectl apply -f egress-policy.yaml
kubectl get ciliumegressgatewaypolicy
```

Read the fields in order.

## Which Pods

The list `selectors` holds one or more entries. Each entry has a `podSelector` that selects Pods by label. The special label `io.kubernetes.pod.namespace` limits the selector to a namespace. Without it the selector matches Pods with the label in every namespace. A Pod is selected when it matches any entry.

The `decoy` Pod has the label `app=decoy`. It does not match the selector, so its traffic does not use the gateway.

## Which destinations

The list `destinationCIDRs` names the destinations that use the gateway. Traffic from a selected Pod to an address inside one of the CIDRs goes through the gateway. Traffic from the same Pod to any other address leaves from its own node. The range 198.51.100.0/24 is a documentation range, and no real host answers it. It stands for an external system.

The list `excludedCIDRs`, covered in the next module, removes ranges from the destinations.

## Which gateway

The block `egressGateway` has two parts. The `nodeSelector` chooses the gateway node by label. The policy takes the node that matches. The second part sets the source address:

- `interface: eth0` uses the first IPv4 address of that interface on the gateway node as the egress address.
- `egressIP: 192.168.8.10` uses a specific IPv4 address that the gateway node must own.

Use only one of the two. If you set neither, Cilium uses the primary address of the gateway node, which is the address of the interface that has the default route. A stable `egressIP` is useful when the address is a secondary address that a firewall allows. The playground uses `interface` because the address of a kind node is not known in advance.

## What the datapath does

Cilium turns the policy into entries in an eBPF map on every node. For each selected local Pod, an entry holds the source address of the Pod, the destination CIDR, the egress address and the address of the gateway node.

- On the node of the Pod, the datapath matches a packet against the map. It forwards the packet to the gateway node, through the tunnel or the direct route of the cluster.
- On the gateway node, the datapath rewrites the source address to the egress address and sends the packet out. It remembers the connection, so the reply goes back to the node of the Pod.

The decision is made by the eBPF program in the kernel, so no extra proxy or Pod handles the traffic.

## Verify

Check in three steps. First, the policy object exists:

```sh
kubectl get ciliumegressgatewaypolicy starfleet-egress -o yaml
```

Second, the gateway node carries the label:

```sh
kubectl get nodes -l egress-node=true
```

Third, ask the agent on the node of the Pod what it programmed. The agent pod runs on the node `...-worker2`:

```sh
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=<worker2-node-name> -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

The output has four columns: Source IP, Destination CIDR, Egress IP and Gateway IP. The Source IP is the address of `shuttle`, the Destination CIDR is 198.51.100.0/24 and the Gateway IP is the address of the gateway node. The Egress IP shows 0.0.0.0 on every node except the gateway node, because only the gateway node applies the source address. The `decoy` Pod has no entry.

```sh
kubectl -n starfleet get pod shuttle -o jsonpath='{.status.podIP}{"\n"}'
kubectl get node -l egress-node=true -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

Compare the two addresses with the table.

## What the check does not prove

The table proves that Cilium has chosen the gateway and the destination. It does not prove which address an outside host sees. In this cluster the destination range is not a real host, and Cilium skips the gateway for destinations that lie inside the cluster, such as a Pod or another node. To see the source address end to end, you need a host outside the cluster that logs the connection. The labs therefore check the map and the policy, which are the parts of the mechanism that you control.

## What to remember

A `CiliumEgressGatewayPolicy` combines a pod selector, destination CIDRs and a gateway selector with `interface` or `egressIP`. Every node turns it into eBPF entries. The node of the Pod forwards matching traffic to the gateway, and the gateway rewrites the source address. Read `cilium-dbg bpf egress list` to see the entries, and expect the Egress IP to be `0.0.0.0` except on the gateway node.

## Common pitfalls

> [!WARNING]
> A pod selector without the namespace label matches the label in every namespace. Do not set both `interface` and `egressIP`. A Pod that the policy does not select leaves with the node address, so a missing entry in the table means that the selector does not match.
