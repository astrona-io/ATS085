---
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Starting Environment

Two kind clusters, `west` and `east`, run Cilium 1.21.0-pre.4 and are connected with Cluster Mesh; `cilium clustermesh status` is healthy in both. Each cluster has the namespace `starfleet-085-040-cap-01` with the Deployments `probe`, `bridge` and `scout` (two replicas each) behind Services of the same names on port 80, and the client pod `shuttle`, which has `curl`. Each backend answers with its Service and cluster name, for example `probe from west`. No Service has a `service.cilium.io` annotation, so every Service is local to its cluster.
