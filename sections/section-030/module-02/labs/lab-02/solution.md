---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Move The Gateway Node By Changing Labels: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-02-02)"
```

## Step 1: Read the start state

```sh
kubectl get nodes -L egress-node
kubectl get ciliumegressgatewaypolicy starfleet-egress -o yaml
```

Only `...-worker` has the label. The policy selects the gateway by that label.

## Step 2: Label the new node first

```sh
kubectl label node <WORKER2_NAME> egress-node=true
```

Replace `<WORKER2_NAME>` with the node name that ends in `-worker2`. Labelling the new node before removing the old label keeps a matching gateway at all times.

## Step 3: Remove the old label

```sh
kubectl label node <WORKER_NAME> egress-node-
```

Replace `<WORKER_NAME>` with the node name that ends in `-worker`.

## Step 4: Check

```sh
kubectl get nodes -L egress-node
NODE=$(kubectl -n starfleet get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

Only `...-worker2` has the label, and the table names its address as the gateway.

Submit with `astrona submit -c sections/section-030/module-02/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-030-02-02`.

## Common pitfalls

> [!WARNING]
> Removing the old label first leaves the policy without a gateway, and the traffic of the selected Pods is dropped until a node matches. Editing the policy instead of moving the label is not what the task asks.
