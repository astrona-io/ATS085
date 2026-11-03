---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Summary

A `LoadBalancer` Service needs an external address, and a cluster without a cloud provider has no controller that gives one. Cilium LB IPAM gives addresses from pools, and L2 announcements make a flat network deliver traffic for those addresses to a node.

## What you learned

A `CiliumLoadBalancerIPPool` lists address blocks and an optional service selector. Pools must not overlap, and a conflicting pool is unused. The Service condition `io.cilium/lb-ipam-request-satisfied` shows whether the request worked, and the reason `no_pool` shows that no pool matches. The annotation `lbipam.cilium.io/ips` requests specific addresses.

A pool does not make an address reachable from outside. On a flat network, a `CiliumL2AnnouncementPolicy` makes one node answer ARP requests for the address. Nodes compete for a lease named `cilium-l2announce-` plus the Service, and the holder answers. If the holder fails, another node takes the lease. The feature needs kube-proxy replacement, a raised client rate limit and at least one policy with `loadBalancerIPs` or `externalIPs` set to `true`.

A `serviceSelector` ties a pool to Services by label, and a pool without one accepts all Services. A block is a `cidr` or a `start` and `stop` range. The annotation `lbipam.cilium.io/ips` requests a fixed address, and `lbipam.cilium.io/sharing-key` lets Services with different ports share one address. When something fails, check in this order: the address of the Service, the pool status, the lease of the announcement and the answer on the network.

- Pool gives the address, policy announces it.
- Read the Service condition first when an address is missing.
- Read the lease holder to find the announcing node.
- `externalTrafficPolicy: Local` does not work with L2 announcements.
- A pending Service points to the pool and its selector.
- A missing lease points to the policy or the setting `l2announcements.enabled`; a lease without reachability points to the network.

<!-- astrona:playground:destroy -->
