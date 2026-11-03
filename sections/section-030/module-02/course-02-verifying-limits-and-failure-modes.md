---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Verifying, Limits And Failure Modes

An egress gateway is a single point on the path of the traffic. This part explains how to verify that it does what you meant, what its limits are, and what happens to the traffic when something fails.

## Read the table with care

The command is `cilium-dbg bpf egress list`, and you run it in the agent pod on the node of the selected Pod. Each line has four columns:

| Column | Meaning |
| --- | --- |
| Source IP | The address of a selected local Pod |
| Destination CIDR | A destination range of the policy |
| Egress IP | The source address to apply. It is `0.0.0.0` on every node except the gateway node |
| Gateway IP | The address of the gateway node |

The table has lines only for the Pods that run on the node of the agent, so a Pod on another node does not appear. An empty table means one of three things: the policy does not match any local Pod, no node matches the gateway selector, or the feature is not enabled.

Check the possible causes in this order:

```sh
kubectl get ciliumegressgatewaypolicy
kubectl get nodes -l egress-node=true
kubectl -n starfleet get pod --show-labels
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep -i EnableIPv4EgressGateway
```

The first command shows that the policy exists. The second shows that a gateway node carries the label. The third compares the Pod labels with the selector, and the fourth shows that the agent has the feature on.

## What the check cannot show

The table proves the decision, not the address that an outside host sees. Cilium does not use the gateway for destinations inside the cluster, such as Pods, Services and other nodes. For that reason you cannot prove the source address by calling a Pod or a node. To prove it end to end you need an external host that logs the source address of incoming connections. Without one, the table, the policy and the address of the gateway node are the evidence.

## Failure modes

**No gateway node.** If no node matches the `nodeSelector`, the selected Pods lose access to the destination ranges. Cilium drops their traffic instead of sending it from the node of the Pod. This is intentional. A fallback would break the promise that the traffic always leaves with the known address. Remove the label from the node in the playground, wait for the table to change and then restore it, to see the effect on the table.

**A pinned gateway.** Each selected Pod uses one gateway node. Several Pods can use different gateways only if different policies select them. All traffic of one Pod goes through one node, so that node limits the bandwidth. To spread load, split the Pods over several policies and gateway nodes.

**A node failure.** If the gateway node fails, traffic to the destinations stops until the policy points at a working node. A node selector that matches several nodes does not give automatic fail-over of a fixed address, because a second node has its own address. For high availability with a fixed address, the address itself must move, for example as a secondary address that you assign to the new node.

**Unsupported setups.** The feature needs the identity allocation mode `crd`. It is not compatible with Cluster Mesh or with `CiliumEndpointSlice`. If one of them is on, the policy has no effect or the feature does not start.

**Wrong selection.** A label typo selects no Pod, so the table has no entry, and the Pod leaves with the node address. This is silent: the traffic still works, but the firewall now sees the node address and refuses it. Always compare the table with the Pod labels.

## A short diagnosis routine

When traffic from a Pod is refused by the external firewall, do these steps:

1. Read the table on the node of the Pod. No line for the Pod means that the selector or the destination does not match.
2. Check the Gateway IP in the line. It must be the address of the intended gateway node.
3. Check that the destination address of the failing connection lies inside a destination range and outside every excluded range.
4. Check on the gateway node that the egress address exists on its interface.
5. Check on the firewall that it allows the egress address.

The order follows the path of the packet, from the Pod to the outside.

## Try it: remove the gateway

Break the setup on purpose and watch the table. Remove the label from the gateway node:

```sh
kubectl label node <gateway-node-name> egress-node-
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

The label name ends with a minus sign, which removes the label. The entries of the selected Pods change: no node matches the gateway selector, so the policy has no gateway and the traffic of the selected Pods to the destination range is dropped. Add the label again and the entries return:

```sh
kubectl label node <gateway-node-name> egress-node=true
```

This is the reason to watch the label and the node as part of the service. If another team removes the label during node maintenance, the traffic of every selected Pod stops.

## Plan gateway nodes

A few rules make the setup easier to run:

- Use a dedicated node, or a small group of nodes, for the gateway role, and keep other workloads off it with a taint, so that gateway traffic does not compete with applications.
- Give the node a clear label, and document that the label is part of the policy.
- Use one policy per team or per destination, so that a change for one team does not touch another.
- Keep the destination list short and specific, and write down which firewall rule each range belongs to.
- Monitor the node: it carries the traffic of every selected Pod, so its network bandwidth is the limit.

## What to remember

`cilium-dbg bpf egress list` shows the decision for the Pods of one node. The Egress IP is `0.0.0.0` except on the gateway node. Without a matching gateway node the traffic is dropped, and one Pod uses one gateway at a time. The feature needs the `crd` identity mode and does not work with Cluster Mesh or `CiliumEndpointSlice`. Internal destinations skip the gateway, so only an external host proves the source address.

## Common pitfalls

> [!WARNING]
> A missing line in the table does not break the traffic. The Pod leaves with the node address, and only the firewall notices. Removing the label from the gateway node drops the traffic of every selected Pod. Do not test the feature by calling another Pod or node, because those destinations skip the gateway.
