---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Exporting A Service

A Service becomes visible to the other clusters only when someone exports it. This part exports the `probe` Service from both clusters, reads the conditions of the `ServiceExport` and finds the `ServiceImport` that Cilium creates.

## Write the export

A `ServiceExport` has the name and namespace of the Service and nothing else. Save this as `serviceexport-probe.yaml`:

```yaml
apiVersion: multicluster.x-k8s.io/v1beta1
kind: ServiceExport
metadata:
  name: probe
  namespace: starfleet
```

The API group is `multicluster.x-k8s.io`. Version `v1beta1` came with mcs-api v0.5.0 and is the one the Cilium 1.20 documentation uses; older guides show `v1alpha1`. Check what your cluster serves with `kubectl api-resources --api-group=multicluster.x-k8s.io`.

Apply it in `west`:

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> apply -f serviceexport-probe.yaml
```

Then check the result:

```sh
kubectl --context <west-context> -n starfleet get serviceexport probe
kubectl --context <west-context> -n starfleet get serviceexport probe -o jsonpath='{range .status.conditions[*]}{.type}={.status}{"\n"}{end}'
```

The conditions tell what the implementation did. The condition `Valid` is `True` when the Service exists and can be exported. The condition `Ready` is `True` when the export is processed. Read the `reason` and `message` fields when a condition is `False`.

## Export from the second cluster

With one export, the cluster set has one exporter. Apply the same file in `east`:

```sh
kubectl --context <east-context> apply -f serviceexport-probe.yaml
```

Then look for the import in both clusters:

```sh
kubectl --context <west-context> -n starfleet get serviceimport
kubectl --context <east-context> -n starfleet get serviceimport
```

Both clusters show a `ServiceImport` named `probe`. Its type is `ClusterSetIP`, which means the imported Service has a virtual address of its own. Read the full object to see the ports:

```sh
kubectl --context <west-context> -n starfleet get serviceimport probe -o yaml
```

The `spec.ports` field repeats the ports of the exported Services, and `spec.type` is `ClusterSetIP`. The status lists the clusters that export the Service.

## A derived Service

For an imported `ClusterSetIP` Service, Cilium creates a normal Service in the namespace. Its name starts with `derived-`. This Service gives the imported Service a virtual address in the cluster, and the load balancer in the datapath uses it to reach the backends of both clusters.

```sh
kubectl --context <west-context> -n starfleet get svc
```

The list contains the original Service `probe` and a derived Service. Do not edit the derived Service, because the controller recreates it.

## What to remember

A `ServiceExport` has no spec: name and namespace are enough. Its conditions say whether the Service is valid and ready. When a Service is exported, every cluster in the set receives a `ServiceImport`, and Cilium creates a derived Service for the virtual address. The next question is how a client uses it.

## Common pitfalls

> [!WARNING]
> Exporting from only one cluster still creates an import, but the set has one exporter. An export of a Service that does not exist reports `Valid` as `False`. Different ports in the two clusters produce a conflict condition.
