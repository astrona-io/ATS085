# Overview: Multi-Cluster Services API (Playground)

This is a playground, not a lab. It starts two kind clusters (Kubernetes v1.37.0) named `west` and `east`, installs Cilium 1.21.0-pre.4 in both and connects them with Cluster Mesh. The Multi-Cluster Services API support of Cilium is on. There is no task, no `astrona submit` and no pass or fail. The environment needs about 8 GiB of memory and several minutes to start.

The **Hubble UI (west)** and **Hubble UI (east)** tabs show the service map and the flows of each cluster.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The current context `kind-astro-ats-085-playground-040-03` is `west`; the `east` cluster always has the context `kind-astro-ats-085-playground-040-03-east`.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-040-01)"
```

## What is in the clusters

| Cluster | Namespace | Objects |
| --- | --- | --- |
| `west` and `east` | `starfleet` | Services `probe`, `bridge` and `scout` that answer `<name> from <cluster>`, and the client Pod `shuttle` |

## Practice tasks

- List the custom resource definitions for `ServiceExport` and `ServiceImport`.
- Export `probe` from `west` only, then from both clusters, and read the `ServiceImport` in each cluster.
- Resolve `probe.starfleet.svc.clusterset.local` and `probe.starfleet.svc.cluster.local` from `shuttle` and compare the addresses.
- Send twenty requests to each name and count the answers.
- Change a Service port in `east` to create a conflict and read the conditions of the `ServiceExport`.
