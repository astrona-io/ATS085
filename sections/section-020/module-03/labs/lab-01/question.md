---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Peer A Cluster With A BGP Router And Advertise A Service

Solve this question on: `terminal`

The router in the Pod `frr` in the namespace `bgp` uses ASN 65000 and runs in the host network of the node `...-worker2`. It expects a neighbour with ASN 65001 at the address of the node `...-worker`, which has the label `bgp=enabled`. The Service `bridge` in `starfleet` has an address from the pool `starfleet-pool`, but the router has no route to it, because no Cilium BGP object exists.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-03-01)"
```

Change the cluster so that:

1. A `CiliumBGPPeerConfig` named `router` uses the address family IPv4 unicast and selects advertisements with the label `advertise: bgp`.
2. A `CiliumBGPClusterConfig` named `starfleet-bgp` selects the nodes with `bgp=enabled`. Its instance uses the local ASN 65001, and its peer is the router with ASN 65000 at the address of the node `...-worker2`, using the peer configuration `router`.
3. A `CiliumBGPAdvertisement` named `services` with the label `advertise: bgp` announces the LoadBalancer addresses of Services.

When you finish, the session on the router must be `Established`, and the router must have a BGP route for the address of `bridge`. Do not change the router, the pool or the Service.
