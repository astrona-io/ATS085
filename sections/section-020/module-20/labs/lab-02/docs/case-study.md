---
exam_objectives:
- Implementing Routing to Expose Networks
---
# Starting Environment

The cluster is a kind cluster (Kubernetes v1.37.0) with one worker. Cilium 1.21.0-pre.4 replaces kube-proxy. The namespace `starfleet-085-020-02-02` runs the Deployment `bridge` (two replicas of an HTTP server that answers `bridge` on port 5678) and two Services of type `LoadBalancer` that select it: `bridge` on port 80 and `bridge-metrics` on port 9090. Both have the label `pool: starfleet` and no annotations, and both external addresses are `<pending>`, because no `CiliumLoadBalancerIPPool` exists. The pod `shuttle` in the same namespace has `curl`.
