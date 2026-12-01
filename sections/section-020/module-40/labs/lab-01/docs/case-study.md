---
exam_objectives:
- Implementing Routing to Expose Networks
---
# Starting Environment

The cluster is a kind cluster (Kubernetes v1.37.0) with one worker. Cilium 1.21.0-pre.4 replaces kube-proxy and runs its ingress controller in `dedicated` mode, so every Ingress gets its own `LoadBalancer` Service. The IngressClass `cilium` exists, and the pool `starfleet-pool` (`192.168.250.200` to `192.168.250.220`, no selector) hands out addresses.

The namespace `starfleet-085-020-04-01` runs two versions of an application: the Service `scout-v1` answers `scout v1` and the Service `scout-v2` answers `scout v2`, both on port 80 and on every path. The pod `shuttle` has `curl`. No Ingress exists.
