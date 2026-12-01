---
exam_objectives:
- Implementing Routing to Expose Networks
---
# Starting Environment

The cluster runs Cilium 1.21.0-pre.4 without kube-proxy, with the Gateway API on. The cluster-wide `CiliumLoadBalancerIPPool` `starfleet-pool` holds the addresses `192.168.250.200` to `192.168.250.205` and serves only Services in the namespace `starfleet-085-020-01-02`, through the selector key `io.kubernetes.service.namespace`.

The namespace `starfleet-085-020-01-02` runs the Deployment and Service `scout-v1` (answers `scout v1`), the client pod `shuttle` with `curl`, the Gateway `starfleet-gateway` with an HTTP listener on port 80, and the HTTPRoute `scout-route` to `scout-v1`. That gateway has an address from `starfleet-pool`.

The namespace `outpost-085-020-01-02` runs the Deployment and Service `probe` (answers `probe outpost`), the Gateway `outpost-gateway` with an HTTP listener on port 80, and the HTTPRoute `probe-route` to `probe`. No pool serves this namespace, so `outpost-gateway` has no address and is not `Programmed`.
