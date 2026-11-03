---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Cross-Cluster Service Discovery And Load Balancing

This section explains how Services work across clusters. It covers what Cilium Cluster Mesh needs and how clusters are connected, how a global Service merges backends from several clusters, and how affinity, the shared annotation and the remote state cache control the traffic between them.

## Modules

**Connecting Clusters And Discovering Global Services**

- Name the requirements for a Cluster Mesh.
- Enable and connect two clusters with the cilium command-line tool.
- Mark a Service as global and verify the merged backends.

**Failover, Affinity And Shared Services**

- Prefer local or remote backends with the affinity annotation.
- Explain failover to another cluster.
- Stop a cluster from offering its backends with shared false.
- Explain the cache of remote state.

**Multi-Cluster Services API**

- Export a Service with a ServiceExport and read the ServiceImport.
- Call the clusterset.local name.
- Explain conflicts and removal of exports.

## Labs and quiz

The labs are marked UNTESTED: they passed static checks and have not been run. The capstone lab combines the skills of the section. The quiz has single-choice questions and a pass score of 70 percent.
