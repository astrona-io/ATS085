---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Send A Pod Through The Egress Gateway: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-01-01)"
```

## Step 1: Look at the state

```sh
kubectl get nodes --show-labels | grep egress-node
kubectl -n starfleet get pods -o wide --show-labels
kubectl get ciliumegressgatewaypolicy
```

One node has the label, two Pods run on the other worker, and no policy exists.

## Step 2: Create the policy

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

```sh
kubectl apply -f egress-policy.yaml
```

## Step 3: Check

Find the agent on the node of the Pods and read the table:

```sh
NODE=$(kubectl -n starfleet get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl -n starfleet get pod shuttle decoy -o custom-columns=NAME:.metadata.name,IP:.status.podIP
kubectl get node -l egress-node=true -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

The table must have a line with the address of `shuttle`, the destination `198.51.100.0/24` and the address of the gateway node. No line may have the address of `decoy`. Repeat the command after a few seconds if the table is empty. Submit with `astrona submit -c sections/section-030/module-01/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-030-01-01`.

## Common pitfalls

> [!WARNING]
> The label `io.kubernetes.pod.namespace` must be in the pod selector, or Pods in other namespaces with the same label also match. Set `interface` or `egressIP`, not both. The table of an agent lists only the Pods on its own node, so read it on the node of `shuttle`.
