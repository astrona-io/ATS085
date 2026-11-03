---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Addresses For Services: LB IPAM And L2 Announcements

A Service of type `LoadBalancer` asks the platform for an external address. In a cloud, the cloud provider answers. In a cluster that runs on your own machines there is no provider, so the Service waits with the address `<pending>` forever. Cilium fills this gap with two features: load balancer IP address management (LB IPAM) gives the Service an address from a pool, and layer 2 (L2) announcements make the network deliver traffic for that address to a node.

Keep one sentence in mind: **a pool gives the address, and an announcement tells the local network which node owns it.** You will create a pool, watch a waiting Service receive an address, and create an announcement policy that elects a node for the address.

The module has four parts. The first part explains pools, selectors, the status that reports success and the ways to request a specific address. The second part explains how a node answers address resolution requests for the address, how Cilium elects that node with a lease, and which settings the feature needs. The third part selects Services for a pool, requests fixed addresses and shares one address between Services. The fourth part diagnoses pools and announcements step by step.

## Learning objectives

After this module you can:

- Explain why a `LoadBalancer` Service has no address without a provider.
- Write a `CiliumLoadBalancerIPPool` with address blocks and a service selector.
- Read the condition that says whether the address request was satisfied.
- Explain how L2 announcements use Address Resolution Protocol (ARP) and leases.
- Write a `CiliumL2AnnouncementPolicy` and verify the lease and the holder node.
- Select Services for a pool with a `serviceSelector`, request a fixed address and share an address with `lbipam.cilium.io/sharing-key`.
- Diagnose a pending Service, a missing lease and an unreachable address in the right order.

## Before you start

You need to know that an IP address belongs to one network, and that on an Ethernet network a device finds the hardware address of a neighbour with ARP. A Service of type `LoadBalancer` is a Service that also asks for an external address.

Your playground is a two-node kind cluster running Kubernetes 1.35. Cilium 1.20.4 replaces kube-proxy, and its L2 announcement feature is on. There is no pool and no policy yet.

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployment and Service `bridge` | An application and a `LoadBalancer` Service with the label `pool: starfleet`; its address is pending |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
