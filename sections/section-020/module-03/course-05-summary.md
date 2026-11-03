---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Summary

The Border Gateway Protocol (BGP) lets cluster nodes tell routers which addresses they own. The Cilium BGP control plane runs the protocol in the Cilium agent, so Service addresses and Pod networks become routes in the network.

## What you learned

BGP sessions run between peers with autonomous system numbers over TCP port 179. A session between different numbers is external BGP, and it reaches the established state when both sides agree on addresses and numbers. Layer 2 announcements suit one flat network, and BGP suits routed networks and traffic spread over several nodes.

A `CiliumBGPClusterConfig` selects nodes and lists instances with a local number and peers. A `CiliumBGPPeerConfig` holds timers, graceful restart and the address families, and it selects advertisements by label. A `CiliumBGPAdvertisement` chooses what to announce: Pod networks, and LoadBalancer, cluster and external addresses of Services that match a selector. Attributes such as communities tag routes for the router.

- The agent needs `bgpControlPlane.enabled=true`.
- A Service advertisement needs a selector.
- `externalTrafficPolicy: Local` makes only nodes with a backend announce the address.
- `cilium bgp peers` and the router summary show the session state from both sides.
- Faults appear in order: node configuration, session, received prefixes, installed routes, traffic.

<!-- astrona:playground:destroy -->
