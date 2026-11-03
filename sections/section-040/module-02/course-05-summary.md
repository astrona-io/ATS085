---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Summary

A global Service shares backends across clusters. Two annotations decide how: affinity chooses what a client prefers, and `shared` decides what a cluster offers.

## What you learned

The annotation `service.cilium.io/affinity` takes `local`, `remote` or `none`. With `local`, the clients of that cluster use local backends, and remote backends take over only when no local backend is available. The annotation affects the clients of the cluster where it is set.

The annotation `service.cilium.io/shared: "false"` stops a cluster from offering its backends to the others. The cluster still uses the remote backends. The agents keep the last known remote state when a connection breaks, for as long as `clustermesh.cacheTTL` allows, and its default `0s` has no limit.

For a global Service without affinity, the share of each cluster follows its number of backends. The datapath chooses a backend for each connection, so a long-lived connection stays on one backend. A healthy mesh needs the status of the connections, the service counts and a real request to agree. A symptom points to a cause: the connection, the certificates, the annotations or the affinity.

- Affinity is a preference and not a limit.
- Failover needs no change by the client.
- `shared: "false"` is one way: others stop seeing your backends.
- Check with requests and `cilium-dbg service list --clustermesh-affinity`.
- Changing the replica counts changes the balance.
- `cilium connectivity test --multi-cluster` tests traffic between clusters.

<!-- astrona:playground:destroy -->
