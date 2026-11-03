---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Conflicts, Removal And Choosing An Approach

An export is not always clean. Two clusters may define the same Service differently, and a team may stop exporting. This part covers what happens in both cases, and when to use the MCS-API instead of the Cilium annotation.

## Conflicts

All exporting clusters must describe the Service in the same way. If the ports differ, or one cluster uses a headless Service and the other a normal Service, the implementation cannot build one `ServiceImport`. It marks the `ServiceExport` with a condition of the type `Conflict`. The oldest export wins, which means the first cluster to export decides the definition.

Create a conflict on purpose. Change the port of the Service `probe` in `east` and read the conditions:

<!-- astrona:playground:renew -->

```sh
kubectl --context <east-context> -n starfleet patch svc probe --type=json -p='[{"op":"replace","path":"/spec/ports/0/port","value":8080}]'
kubectl --context <east-context> -n starfleet get serviceexport probe -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

The `east` export reports a conflict condition. Restore the port to 80 with the same command, and the condition clears:

```sh
kubectl --context <east-context> -n starfleet patch svc probe --type=json -p='[{"op":"replace","path":"/spec/ports/0/port","value":80}]'
```

## Removing an export

Deleting a `ServiceExport` removes the cluster from the set for that Service. The other clusters keep their imports as long as one exporter remains. When the last export is deleted, the `ServiceImport` objects and the derived Services disappear.

```sh
kubectl --context <east-context> -n starfleet delete serviceexport probe
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe.starfleet.svc.clusterset.local; done' | sort | uniq -c
```

After the delete, the answers come from `west` only. Traffic does not fail, because the remaining exporter still serves the name.

## Annotation or API

Both approaches use the same Cluster Mesh load balancing. They differ in how a team states intent.

| Question | Annotation | MCS-API |
| --- | --- | --- |
| Which object? | `service.cilium.io/global` on the Service | `ServiceExport` and `ServiceImport` |
| Which name does the client call? | The local name | `clusterset.local` |
| Is it a standard? | Cilium feature | Kubernetes API |
| Works with other implementations? | No | Yes |
| Local name reaches remote Pods? | Yes | No |

Use the annotation when you want existing clients to use remote backends without changes. Use the MCS-API when you want an explicit name for the cluster set, or when other tools in the platform also read the API.

## What to remember

Exports from clusters must agree on ports and type, or a conflict condition appears. Deleting an export removes the cluster from the set, and the last delete removes the import. The annotation keeps the local name and merges backends, and the MCS-API adds an explicit `clusterset.local` name.

## Common pitfalls

> [!WARNING]
> Changing a port in one cluster breaks the combined Service for the oldest-wins rule. Deleting the last `ServiceExport` removes the derived Service, and clients of the `clusterset.local` name then fail. Do not mix the annotation and an export for the same Service without a reason.
