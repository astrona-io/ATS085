# Multi-Cluster Services API

The Cilium annotation `service.cilium.io/global` merges Services across clusters, but it is a Cilium feature. The Kubernetes Multi-Cluster Services API (MCS-API) is the standard way to describe the same idea. A team marks a Service for export with a `ServiceExport` object, and every cluster in the set receives a `ServiceImport` object and a new DNS name. Cilium can implement the API on top of Cluster Mesh.

Keep one sentence in mind: **a ServiceExport in a cluster makes the Service with the same name a member of a cluster set, and each cluster gets a ServiceImport and the DNS name `<service>.<namespace>.svc.clusterset.local`.** You will enable the API, export a Service from two clusters and call the imported name.

The module has four parts. The first part explains the objects and what Cilium adds. The second part exports a Service. The third part consumes it with the cluster set DNS name. The fourth part covers the rules for conflicts, removal and the choice between the annotation and the API.

## Learning objectives

After this module you can:

- Name the MCS-API objects and say which one a producer and a consumer cluster use.
- Enable the MCS-API support in Cilium Cluster Mesh.
- Export a Service with a `ServiceExport` and read its conditions.
- Resolve a `clusterset.local` name and see answers from both clusters.
- Choose between the global annotation and the MCS-API.

## Before you start

You need to know how Cluster Mesh connects two clusters and what the global Service annotation does. Cluster Mesh joins clusters so that Cilium agents know the Pods and Services of every cluster.

Your playground has two single-node kind clusters running Kubernetes 1.37, named `west` and `east`. Cilium 1.21.0-pre.4 runs in both with Cluster Mesh and the MCS-API support turned on. The context of `west` is `kind-astro-ats-085-playground-040-03` and the context of `east` is always `kind-astro-ats-085-playground-040-03-east`; in the commands, `<west-context>` and `<east-context>` stand for these two names.

| Cluster | Namespace | Objects |
| --- | --- | --- |
| `west` and `east` | `starfleet` | Services `probe`, `bridge` and `scout` that answer `<name> from <cluster>`; a client Pod `shuttle` |

No Service is exported yet. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
