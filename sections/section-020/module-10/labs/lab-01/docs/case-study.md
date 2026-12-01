---
exam_objectives:
- Implementing Routing to Expose Networks
---
# Starting Environment

The cluster runs Cilium 1.21.0-pre.4 without kube-proxy, with the Gateway API on. The cluster-wide `CiliumLoadBalancerIPPool` `starfleet-pool` holds the addresses `192.168.250.200` to `192.168.250.205` and serves every Service.

The namespace `starfleet-085-020-01-01` runs the Deployment and Service `scout-v1`, which answer `scout v1` on port 80, and the client pod `shuttle` with `curl`. The Gateway `starfleet-gateway` of the class `cilium` has one HTTP listener on port 80. It asks for the address `192.168.250.200` with the annotation `io.cilium/lb-ipam-ips` under `spec.infrastructure.annotations`, and it is `Programmed` at that address. The HTTPRoute `scout-route` sends every request to `scout-v1`.
