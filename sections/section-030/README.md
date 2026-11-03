---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Egress Gateways For Cluster Exit Traffic

This section explains how to give selected Pods a stable source address when they call systems outside the cluster. It covers why a node address is a poor identity, how the Cilium egress gateway forwards traffic to a gateway node, how to narrow a policy, and how to read the table the datapath builds from it.

## Modules

**A Stable Source Address With An Egress Gateway**

- Explain why Pod traffic leaves with a node address and why that is a problem.
- Name the settings that switch the egress gateway on.
- Write a CiliumEgressGatewayPolicy and verify it with cilium-dbg bpf egress list.

**Selecting Pods, Destinations And Gateways**

- Narrow a policy by pod labels, namespace labels and destination CIDRs.
- Use excludedCIDRs and choose between interface and egressIP.
- Name the failure modes: no gateway node, one pinned gateway and unsupported setups.

## Labs and quiz

The labs are marked UNTESTED: they passed static checks and have not been run. The capstone lab combines the skills of the section. The quiz has single-choice questions and a pass score of 70 percent.
