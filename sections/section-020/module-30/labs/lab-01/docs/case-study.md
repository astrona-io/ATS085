---
exam_objectives:
- Implementing Routing to Expose Networks
---
# Starting Environment

The cluster is a kind cluster (Kubernetes v1.37.0) with two workers. Cilium 1.21.0-pre.4 replaces kube-proxy and has the BGP control plane turned on. The node `<cluster>-worker` has the label `bgp=enabled`. An FRRouting router runs in the pod `frr` in the namespace `bgp-085-020-03-01`, in the host network of the node `<cluster>-worker2`. It uses ASN 65000 and expects a neighbour with ASN 65001 at the InternalIP of `<cluster>-worker`; it accepts routes without a policy.

The namespace `starfleet-085-020-03-01` runs the Deployment `bridge` behind the `LoadBalancer` Service `bridge` (label `pool: starfleet`), which already has an address from the pool `starfleet-pool` (`192.168.250.200` to `192.168.250.220`). No `CiliumBGPClusterConfig`, `CiliumBGPPeerConfig` or `CiliumBGPAdvertisement` exists, so the router has no session and no route.
