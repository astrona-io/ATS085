# Move The Gateway Node By Changing Labels — Solution

You solve this lab with two node labels. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get nodes -L egress-node -o wide
kubectl get ciliumegressgatewaypolicy starfleet-egress -o yaml
```

The policy picks its gateway with `nodeSelector` `egress-node=true`, not by node name. That is why a label change is enough to move the gateway.

## Step 2: label the new gateway (check `new-gateway-labelled`)

Label the new node first. While both nodes carry the label, the policy still has a gateway and traffic keeps flowing.

## Step 3: release the old gateway (checks `old-gateway-released` and `entry-names-new-gateway`)

A label key followed by `-` removes the label. Once only one node carries it, the agents point every row of the policy at that node.

The commands below read the node name prefix into `CLUSTER` and change both labels:

```sh
CLUSTER=$(kubectl get nodes -o name | sed -n 's|^node/\(.*\)-control-plane$|\1|p')
kubectl label node "$CLUSTER-worker2" egress-node=true --overwrite
kubectl label node "$CLUSTER-worker" egress-node-
```

## Step 4: read the egress table (check `entry-names-new-gateway`)

```sh
NODE=$(kubectl -n starfleet-085-030-02-02 get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl get node "$CLUSTER-worker2" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

The row for the address of `shuttle` must name the address of `<cluster>-worker2`. `shuttle` runs on that node, so its traffic now leaves from its own node with that address.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Remove the old label as well. While two nodes carry `egress-node=true`, the agents pick one of them, and it may still be the old node.
>
> Do not edit the policy to name the new node. The task moves the gateway with labels only, and a changed policy fails every check.
>
> Use `egress-node-` with a trailing dash to remove a label. `egress-node=false` keeps a label on the node, it only changes its value.
