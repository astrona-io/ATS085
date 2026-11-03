---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# BGP Routing With The Cilium BGP Control Plane

Layer 2 announcements work only when the clients and the nodes share one layer 2 network, and they send all traffic for an address to one node. Many data centers instead use routers that learn addresses with the Border Gateway Protocol (BGP). The Cilium BGP control plane lets the nodes of a cluster talk BGP to those routers and tell them which Service addresses and Pod networks the cluster owns.

Keep one sentence in mind: **a peering object says who the nodes talk to, an advertisement object says what they announce, and the router installs the routes.** You will configure a BGP session between two cluster nodes and a router, announce a Service address, and read the routes on both sides.

The module has four parts. The first part explains BGP and where it fits next to layer 2 announcements. The second part enables the control plane and writes the cluster configuration and the peer configuration. The third part writes the advertisements for Services and Pod networks. The fourth part verifies the sessions and the routes and covers the failure cases.

## Learning objectives

After this module you can:

- Explain autonomous systems, BGP sessions and route advertisements in plain terms.
- Choose between layer 2 announcements and BGP for exposing Service addresses.
- Enable the BGP control plane and write a `CiliumBGPClusterConfig`, a `CiliumBGPPeerConfig` and a `CiliumBGPAdvertisement`.
- Advertise LoadBalancer addresses and the Pod network.
- Verify sessions and routes on the Cilium side and on the router.

## Before you start

You need to know what an IP address and a network prefix are, what a router does, and how a LoadBalancer Service gets an address from a Cilium pool. A prefix is a network written as an address and a length, such as `10.244.0.0/16`.

Your playground is a three-node kind cluster running Kubernetes 1.35 with Cilium 1.20.4. The BGP control plane is on. A router runs as a Pod on the node `...-worker2` with FRRouting (FRR), an open source routing suite. The node `...-worker` carries the label `bgp=enabled` and is the BGP speaker.

| Object | What it is |
| --- | --- |
| Pod `bgp/frr` | The router, autonomous system number (ASN) 65000, in the host network of `...-worker2` |
| Node `...-worker` | Labelled `bgp=enabled`; its Cilium agent speaks BGP with ASN 65001 |
| `CiliumLoadBalancerIPPool` `starfleet-pool` | Addresses 192.168.250.200 to 192.168.250.220 |
| Service `starfleet/bridge` | A `LoadBalancer` Service that gets an address from the pool |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
