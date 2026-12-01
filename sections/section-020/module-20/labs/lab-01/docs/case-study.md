---
exam_objectives:
- Implementing Routing to Expose Networks
---
# Starting Environment

The cluster is a kind cluster (Kubernetes v1.35.0) with one worker. Cilium 1.20.4 replaces kube-proxy and has L2 announcements turned on. The namespace `starfleet-085-020-02-01` runs the Deployment `bridge` (two replicas of an HTTP server that answers `bridge`) behind the Service `bridge`, of type `LoadBalancer` on port 80, with the label `pool: starfleet`. Its external address is `<pending>`, because no `CiliumLoadBalancerIPPool` exists. The pod `shuttle` in the same namespace has `curl`. No `CiliumL2AnnouncementPolicy` exists.
