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

- Always include the namespace label in a `podSelector`.
- `excludedCIDRs` must lie inside `destinationCIDRs`.
- Read the table on the node of the Pod.
- Internal destinations skip the gateway.
- A selector that matches nothing leaves the Pod on the node address without any error.

<!-- astrona:playground:destroy -->
