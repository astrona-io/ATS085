---
exam_objectives:
- Implementing Routing to Expose Networks
---
# Starting Environment

The cluster is a kind cluster (Kubernetes v1.37.0) with one worker. Cilium 1.21.0-pre.4 replaces kube-proxy and has the Gateway API turned on; the Gateway API CRDs v1.6.3 are installed.

The namespace `starfleet-085-020-01-03` holds the Gateway `starfleet-gateway` of class `cilium`, with one listener `http` on port 80 that accepts routes from the same namespace. Cilium has created a `LoadBalancer` Service for it, but the Gateway has no address, because no `CiliumLoadBalancerIPPool` exists. The Services `scout-v1` and `scout-v2` (port 80) answer `scout v1` and `scout v2` on every path. The pod `shuttle` has `curl`. No HTTPRoute exists.
