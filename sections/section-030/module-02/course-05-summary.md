---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Summary

An egress policy has three dimensions: Pods, destinations and the gateway. Keep each of them narrow, and check the result in the table of the agent.

## What you learned

Select Pods by a purpose label together with the namespace label, and use several entries for several groups. Narrow the destinations with specific CIDRs, and remove ranges that lie inside them with `excludedCIDRs`. Choose `egressIP` for a fixed address and `interface` for a simple one.

The command `cilium-dbg bpf egress list` shows the decision for the Pods of one node. A missing line means that the selector or the destination does not match. If no node matches the gateway selector, the traffic of the selected Pods is dropped. One Pod uses one gateway, and the feature does not work with Cluster Mesh or `CiliumEndpointSlice`.

The label in the node selector binds the policy to a gateway node, so moving the label moves the gateway. Rotate in an order that keeps a gateway matching: allow the new address, label the new node, check the table, then remove the old label. The final proof of the feature is the source address that a server outside the cluster records. The table in the agent shows only the intent of Cilium.

- Always include the namespace label in a `podSelector`.
- `excludedCIDRs` must lie inside `destinationCIDRs`.
- Read the table on the node of the Pod.
- Internal destinations skip the gateway.
- A selector that matches nothing leaves the Pod on the node address without any error.
- A drain does not move the gateway, and a stopped gateway node stops the traffic that uses it.
- Without the policy the access log shows the node of the Pod; with the policy it shows the gateway node.

<!-- astrona:playground:destroy -->
