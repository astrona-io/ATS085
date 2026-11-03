---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Export A Service With The MCS-API

Solve this question on: `terminal`

You have two connected clusters, `west` and `east`. Each has the namespace `starfleet` with the Services `probe` and `bridge`, and a client Pod `shuttle`. The Services answer with their cluster name, for example `probe from west`. Cilium runs with the Multi-Cluster Services API support, and nothing is exported yet.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-03-01)"
```

1. Export the Service `probe` in the namespace `starfleet` from both clusters with a `ServiceExport`.
2. Do not export `bridge`, and do not add the global annotation to any Service.

When you finish, both clusters must have a `ServiceImport` named `probe`. Requests from the `shuttle` Pod in `west` to `http://probe.starfleet.svc.clusterset.local` must be answered by both `probe from west` and `probe from east`. Requests to `http://probe.starfleet.svc.cluster.local` must still be answered only by `probe from west`. Do not change the Deployments.
