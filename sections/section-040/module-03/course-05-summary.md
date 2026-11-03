---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Summary

The Multi-Cluster Services API describes cross-cluster Services with two objects. A person creates a `ServiceExport` in each cluster that owns the Service, and the implementation creates a `ServiceImport` in every cluster of the set. Cilium implements the API on top of Cluster Mesh when `clustermesh.mcsapi.enabled` is on, and it can configure CoreDNS for the `clusterset.local` zone.

## What you learned

A `ServiceExport` has the name and namespace of the Service and no spec. Its conditions show whether the Service is valid and ready. The imported Service has a virtual address through a derived Service, and the name `<service>.<namespace>.svc.clusterset.local` reaches the backends of every exporting cluster. The name `cluster.local` stays local.

All exporters must agree on ports and type. A conflict is reported in the conditions, and the oldest export decides the definition. Deleting an export removes the cluster from the set.

- The annotation keeps the local name and merges backends.
- The API adds an explicit cluster set name and is a Kubernetes standard.
- CoreDNS needs the `clusterset.local` zone.

<!-- astrona:playground:destroy -->
