---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Build An Egress Path For One Team: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-cap-01)"
```

## Step 1: Look at the state

```sh
kubectl get nodes
kubectl get pods -A -o wide --show-labels | grep -E 'shuttle|decoy|dock'
```

Two workers exist, and three Pods run on the second one. `dock` in the namespace `harbor` has the same label as `shuttle`, so the policy needs the namespace label to keep it out.

## Step 2: Label the gateway node

```sh
GATEWAY=$(kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$')
kubectl label node $GATEWAY egress-node=true
kubectl get nodes -l egress-node=true
```

## Step 3: Create the policy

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
  excludedCIDRs:
  - 198.51.100.0/28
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

## Step 4: Check

```sh
NODE=$(kubectl -n starfleet get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl get pod -A -o custom-columns=NS:.metadata.namespace,NAME:.metadata.name,IP:.status.podIP | grep -E 'shuttle|decoy|dock'
kubectl get node -l egress-node=true -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

The table must have a line with the address of `shuttle`, the destination `198.51.100.0/24` and the address of the gateway node. The addresses of `decoy` and `dock` must not appear in a line of the table. Repeat the table command after a few seconds if it is empty. Submit with `astrona submit -c sections/section-030/capstone/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-030-cap-01`.

## Common pitfalls

> [!WARNING]
> Without the namespace label in the selector, `dock` in `harbor` is also selected. A policy with no labelled gateway node drops the traffic of the selected Pods, so label the node first. The excluded range must lie inside the destination range.
