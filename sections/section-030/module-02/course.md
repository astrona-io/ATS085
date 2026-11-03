---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Selecting Pods, Destinations And Gateways, And What Can Fail

A working egress policy is easy to write and easy to write too wide. A selector that matches every Pod and a destination that matches every address sends all traffic of a namespace through one node. This module shows how to narrow a policy, how to read what the datapath did with it, and what happens when the gateway is not there.

Keep one sentence in mind: **the table in the agent is the truth, and the policy is only the request.** If the table does not match what you meant, the policy does not say what you meant.

The module has four parts. The first part explains how to choose Pods, destinations and gateway nodes, including excluded ranges and several selectors. The second part explains how to verify a policy, the limits of the feature and the failure modes. The third part changes the gateway node over time by moving a label. The fourth part proves the source address with a server outside the cluster.

## Learning objectives

After this module you can:

- Select Pods across namespaces and with several selectors.
- Narrow destinations with `excludedCIDRs`.
- Choose between `interface` and `egressIP` and say what each needs on the node.
- Read the egress table and spot a policy that is too wide.
- Name the failure modes: no gateway node, one pinned gateway and unsupported setups.
- Move the gateway role to another node in an order that keeps a matching gateway.
- Prove the source address with an external server and its access log.

## Before you start

You need the pieces from the first module: the `CiliumEgressGatewayPolicy` object, the label on the gateway node and the command `cilium-dbg bpf egress list`.

Your playground is the same three-node kind cluster as before. A policy named `starfleet-egress` already exists, and it is too wide: it selects every Pod in the namespace `starfleet` and sends all destinations through the gateway.

| Object | What it is |
| --- | --- |
| Node `...-worker` | Labelled `egress-node=true`; it is the gateway |
| Node `...-worker2` | Runs the example Pods |
| Pod `starfleet/shuttle` | Labelled `app=shuttle` and `egress=required` |
| Pod `starfleet/decoy` | Labelled `app=decoy` |
| Policy `starfleet-egress` | Selects all Pods in `starfleet` and the destination `0.0.0.0/0` |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
