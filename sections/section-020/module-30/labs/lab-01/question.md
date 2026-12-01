# Peer A Cluster With A BGP Router And Advertise A Service

The router in pod `frr` (namespace `bgp-085-020-03-01`, ASN 65000) runs on the node `<cluster>-worker2` and expects a neighbour with ASN 65001 at the node `<cluster>-worker` (label `bgp=enabled`). It must learn the address of the Service `bridge` in `starfleet-085-020-03-01`.

1. Create a `CiliumBGPPeerConfig` named `router` with the family IPv4 unicast that selects advertisements labelled `advertise: bgp`.
2. Create a `CiliumBGPClusterConfig` named `starfleet-bgp` for the nodes with `bgp=enabled`: local ASN 65001, one peer with ASN 65000 at the InternalIP of `<cluster>-worker2`, using the peer config `router`.
3. Create a `CiliumBGPAdvertisement` named `services`, labelled `advertise: bgp`, that announces the LoadBalancer address of `bridge`.
4. The router shows its session with the node as `Established`.
5. The router has a BGP route for the address of `bridge`.

Do not change the router, the pool, the node labels or the Service.
