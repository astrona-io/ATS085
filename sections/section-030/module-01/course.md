---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# A Stable Source Address With An Egress Gateway

When a Pod talks to a system outside the cluster, the packets leave with the address of the node that carries the Pod. That address can change whenever the Pod moves, and it is shared by every Pod on the node. A firewall that guards a database or a partner API cannot use it as a stable identity. The Cilium egress gateway solves this by sending the traffic of chosen Pods through chosen gateway nodes, so that it leaves with a known address.

Keep one sentence in mind: **a policy picks the Pods and the destinations, and a gateway node sends the traffic out with its own address.** You will turn the feature on, label a gateway node, write a policy and read the table in which the datapath records the decision.

The module has four parts. The first part explains why the source address matters, what the node does without a gateway, and what the feature needs. The second part explains the `CiliumEgressGatewayPolicy` object, how the datapath uses it, and how to check it. The third part removes networks from a policy with `excludedCIDRs` and explains how overlapping policies are resolved. The fourth part combines the policy with network policy.

## Learning objectives

After this module you can:

- Explain why Pod traffic leaves a cluster with a node address, and why that is a problem for allowlists.
- Name the settings that switch the egress gateway on.
- Write a `CiliumEgressGatewayPolicy` with a pod selector, destination CIDRs and a gateway node selector.
- Choose between `interface` and `egressIP` for the gateway.
- Verify the policy with `cilium-dbg bpf egress list`.
- Exclude networks with `excludedCIDRs` and predict which policy wins when several match one Pod.
- Combine a network policy with an egress gateway policy so that the destination is both allowed and sent from a fixed address.

## Before you start

You need to know what a Pod IP address is, what a node is, and that a firewall can allow or deny a connection based on the source address of a packet. Network address translation (NAT) means that a device rewrites an address in a packet. Source NAT (SNAT) rewrites the source address.

Your playground is a three-node kind cluster running Kubernetes 1.35 with one control-plane node and two workers. Cilium 1.20.4 replaces kube-proxy, and the egress gateway feature is on.

| Object | What it is |
| --- | --- |
| Node `...-worker` | Labelled `egress-node=true`; it is the gateway |
| Node `...-worker2` | Runs the example Pods |
| Pod `starfleet/shuttle` | Labelled `app=shuttle` and `egress=required` |
| Pod `starfleet/decoy` | Labelled `app=decoy`; it must not use the gateway |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
