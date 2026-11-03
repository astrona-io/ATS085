---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Local Addresses And Gateway API With Cilium

This section explains how a cluster without a cloud provider serves traffic from a stable address. It covers how Cilium implements the Gateway API, how LB IPAM gives addresses to Services and Gateways, and how L2 announcements make a local network deliver traffic for those addresses to a node.

## Modules

**Gateway API Routing With Cilium**

- Explain what Cilium creates for a Gateway.
- Write an HTTPRoute with path, header and weight matches.
- Read route conditions to find a fault.

**Addresses For Services: LB IPAM And L2 Announcements**

- Explain why a LoadBalancer Service has no address without a provider.
- Write a CiliumLoadBalancerIPPool and read the allocation condition.
- Write a CiliumL2AnnouncementPolicy and verify the lease.

## Labs and quiz

The labs are marked UNTESTED: they passed static checks and have not been run. The capstone lab combines the skills of the section. The quiz has single-choice questions and a pass score of 70 percent.
