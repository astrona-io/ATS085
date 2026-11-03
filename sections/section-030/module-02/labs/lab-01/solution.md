---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Narrow An Egress Policy: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-02-01)"
```

## Step 1: Look at the wide policy

```sh
kubectl get ciliumegressgatewaypolicy starfleet-egress -o yaml
NODE=$(kubectl -n starfleet get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

The table has an entry for both Pods and the destination `0.0.0.0/0`.

## Step 2: Replace the policy

Save this as `narrow.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: starfleet-egress
spec:
  selectors:
  - podSelector:
      matchLabels:
        egress: required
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
kubectl apply -f narrow.yaml
```

## Step 3: Check

```sh
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl -n starfleet get pod shuttle decoy -o custom-columns=NAME:.metadata.name,IP:.status.podIP
```

The table must have a line with the address of `shuttle` and the destination `198.51.100.0/24`, and no line with the address of `decoy`. Repeat the first command after a few seconds if the old lines are still there. Submit with `astrona submit -c sections/section-030/module-02/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-030-02-01`.

## Common pitfalls

> [!WARNING]
> Applying the file replaces the old selector, so keep the namespace label in it. The excluded range must lie inside the destination range. Keep the policy name, or you create a second policy and the wide one stays active.
