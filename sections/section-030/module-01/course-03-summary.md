---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Summary

Pod traffic that leaves the cluster carries the address of the node, which is shared and can change. A Cilium egress gateway sends the traffic of chosen Pods through a gateway node so that it leaves with a stable address.

## What you learned

The feature needs `egressGateway.enabled`, `bpf.masquerade` and kube-proxy replacement. If you switch it on in a running cluster, restart the agent and the operator. A gateway node is chosen by label, and a policy that matches no node drops the traffic of the selected Pods.

A `CiliumEgressGatewayPolicy` holds `selectors` with a `podSelector`, `destinationCIDRs` and an `egressGateway` block with a `nodeSelector` and either `interface` or `egressIP`. Each node turns the policy into eBPF entries. The node of the Pod forwards matching traffic to the gateway, and the gateway rewrites the source address.

- Policy picks Pods, destinations and the gateway.
- Use the namespace label in the pod selector to avoid matches in other namespaces.
- `cilium-dbg bpf egress list` shows Source IP, Destination CIDR, Egress IP and Gateway IP.
- The Egress IP is `0.0.0.0` except on the gateway node.
- The map does not prove the address an outside host sees.

<!-- astrona:playground:destroy -->
