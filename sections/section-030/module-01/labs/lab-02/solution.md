---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Combine A Wide Egress Policy With A Specific One: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-01-02)"
```

## Step 1: Read the addresses

```sh
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}'
```

Note the network of the node addresses. A kind cluster usually uses one `/16` network for the nodes.

## Step 2: Write the two policies

Save this as `egress-policies.yaml`. Replace `<NODE_NETWORK>` with the node network in CIDR form, for example the first two numbers of the node address followed by `.0.0/16`:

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
---
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: decoy-partner
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: decoy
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

```sh
kubectl apply -f egress-policies.yaml
```

## Step 3: Check

```sh
kubectl get ciliumegressgatewaypolicy
NODE=$(kubectl -n starfleet get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

The table has one line for each Pod: `shuttle` with `0.0.0.0/0` and `decoy` with `198.51.100.0/24`. The agent needs some seconds to write the lines.

Submit with `astrona submit -c sections/section-030/module-01/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-030-01-02`.

## Common pitfalls

> [!WARNING]
> Leaving out the namespace label in a `podSelector` also selects Pods of other namespaces. A wide destination without `excludedCIDRs` sends node and Pod traffic to the gateway. Two policies with the same destination for the same Pod have no defined winner.
