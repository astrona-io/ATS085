---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# ServiceExport And ServiceImport

Every cluster has Services that other clusters may want to call. The Kubernetes Multi-Cluster Services API (MCS-API) defines two small objects and one DNS domain that describe this in the same way for every implementation. This part names the objects, shows who creates each one, and shows what Cilium adds so that the objects work.

## The two objects

A `ServiceExport` is an object that a person creates in the cluster that owns a Service. It has the same name and namespace as the Service, and it has no spec. Its existence says that the Service is a member of the cluster set. A cluster set is a group of clusters that trust each other and share namespaces and Services.

A `ServiceImport` is an object that the implementation creates in every cluster of the set. It represents the combined Service: its ports, its type and the clusters that export it. Nobody writes a `ServiceImport` by hand.

```mermaid
flowchart TB
    W["west: ServiceExport probe"] --> M["Cilium Cluster Mesh"]
    E["east: ServiceExport probe"] --> M
    M --> IW["west: ServiceImport probe"]
    M --> IE["east: ServiceImport probe"]
```

The diagram shows that exports go in and Cilium creates an import in every cluster.

## Namespace sameness

The API assumes namespace sameness. A namespace with a given name means the same thing in every cluster of the set. The Services `starfleet/probe` in `west` and `east` are therefore the same application. If their ports differ, the implementation reports a conflict, which the fourth part covers.

## The cluster set DNS name

The imported Service gets a DNS name in the domain `clusterset.local`: `probe.starfleet.svc.clusterset.local`. The normal name `probe.starfleet.svc.cluster.local` still resolves to the local Service only. A client chooses by name whether it wants the local Service or the cluster set.

## What Cilium adds

Cilium implements the API when it runs with the Helm value `clustermesh.mcsapi.enabled=true`. A controller in the `clustermesh-apiserver` watches the `ServiceExport` objects and creates the `ServiceImport` objects. Cilium then uses the same Cluster Mesh load balancing for the backends. With the value `clustermesh.mcsapi.corednsAutoConfigure.enabled=true` Cilium also adds the `clusterset.local` zone to the CoreDNS configuration.

Check that the playground has the custom resource definitions:

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> get crd | grep multicluster
kubectl --context <west-context> -n starfleet get serviceexports,serviceimports
```

The first command lists the definitions for `ServiceExport` and `ServiceImport`. The second command finds no objects yet, because nothing is exported.

## What to remember

The MCS-API has two objects: a `ServiceExport` that a person creates, and a `ServiceImport` that the implementation creates. Names and namespaces must match across clusters. The cluster set name has the domain `clusterset.local`. Cilium implements the API with a controller in the Cluster Mesh API server, and a Helm value turns it on. The next question is how to export a Service.

## Common pitfalls

> [!WARNING]
> Without `clustermesh.mcsapi.enabled=true` the custom resource definitions are not served and `kubectl get serviceexports` fails. A `ServiceExport` in a different namespace than the Service does not export it. Cluster Mesh must be connected first.
