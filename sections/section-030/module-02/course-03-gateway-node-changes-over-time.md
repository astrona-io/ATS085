---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Gateway Node Changes Over Time

A gateway node is an ordinary Kubernetes node, so it gets upgraded, drained and replaced. An egress policy that points at a node by label follows the label, not the node name, and the traffic of the selected Pods follows the policy. This part shows what happens to the traffic when the label moves, when a node stops, and how to rotate a gateway with the least disruption.

## The label is the binding

The policy has a `nodeSelector` that matches the node label `egress-node=true`. The Cilium agent on each node watches the nodes that match. It writes the address of the matching node as the gateway address in its eBPF table. If the label is removed, the node no longer matches, and the agent removes the gateway address from the table.

Check the state of the playground.

<!-- astrona:playground:renew -->

```sh
kubectl get nodes -l egress-node=true
kubectl get ciliumegressgatewaypolicies
```

If the policy list is empty, create a policy for `shuttle` with the destination `198.51.100.0/24` and the gateway selector `egress-node=true`. The policy is the same as the one in the previous exercises.

## Move the gateway to another node

To rotate the gateway, label the new node first, and then remove the label from the old one. In the playground the second worker runs the Pods, so label it for the exercise.

```sh
kubectl label node $(kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$') egress-node=true
kubectl get nodes -l egress-node=true
```

Two nodes now match. A policy with `egressIP` or `interface` uses one gateway node for each Pod, so the table of an agent shows one gateway address for `shuttle`. Which of the two matching nodes it uses can change. Read the table on the node of `shuttle` and note the gateway address.

```sh
NODE=$(kubectl -n starfleet get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

Now remove the label from the original gateway node:

```sh
kubectl label node $(kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$') egress-node-
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

The table shows the new gateway address after the agent reconciles. The source address that the outside world sees changes with it. A firewall at the destination must allow the address of the new node before you move the label.

## Order matters

A safe rotation has four steps. Add the new node address to the firewall allowlist. Label the new node. Check that the table points at a gateway that you want. Remove the label from the old node. If you remove the old label first, traffic of the selected Pods is dropped until a node matches again, because the policy has no gateway.

```mermaid
flowchart TB
    A["allow new node address at firewall"] --> B["label new node"]
    B --> C["read the egress table"]
    C --> D["remove label from old node"]
```

The diagram shows the order that keeps a gateway available during the change.

## Upgrades and drains

A drain evicts Pods but does not change labels, so the node keeps the gateway role while it is cordoned. The gateway function runs in the Cilium agent of that node, and it continues as long as the agent runs. When the node is shut down, its traffic stops. A policy that selects several nodes does not give high availability for one Pod, because each Pod uses one gateway. Plan for a short gap, or use a separate policy for each group of Pods with a different gateway node, so one failure affects only one group.

## What to remember

The label in the node selector binds the policy to a gateway node. Moving the label moves the gateway, and the table of each agent shows the current gateway address. Rotate in an order that keeps a gateway matching: allow the new address, label the new node, check the table, then remove the old label. A drain does not move the gateway, and a stopped node stops the traffic that uses it. The next question is how to prove from the outside which source address a destination sees.

## Common pitfalls

> [!WARNING]
> Removing the label before the new node has it drops the traffic of the selected Pods. A firewall that does not yet allow the new node address blocks traffic after the move. Leaving the extra label on both nodes after the exercise gives the Pods a gateway that can change without notice.
