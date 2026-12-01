# Overview: Connecting Clusters And Global Services (Playground)

This is a playground, not a lab. It starts two kind clusters (Kubernetes v1.37.0) named `west` and `east`, installs Cilium 1.21.0-pre.4 in both and connects them with Cluster Mesh. There is no task, no `astrona submit` and no pass or fail. The environment needs about 8 GiB of memory and several minutes to start.

The **Hubble UI (west)** and **Hubble UI (east)** tabs show the service map and the flows of each cluster.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The current context `kind-astro-ats-085-playground-040-01` is `west`; the `east` cluster always has the context `kind-astro-ats-085-playground-040-01-east`.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-040-01)"
```

## What is in the clusters

| Cluster | Namespace | Objects |
| --- | --- | --- |
| `west` and `east` | `starfleet` | Services `probe`, `bridge` and `scout` that answer `<name> from <cluster>`, and the client Pod `shuttle` |

## Practice tasks

- Run `cilium clustermesh status` on both clusters.
- Call a Pod of `east` by its IP address from `shuttle` in `west`.
- Mark `probe` as global in both clusters and repeat the requests from `shuttle`.
- Read `cilium-dbg service list` before and after the annotation.
- Annotate `probe` in one cluster only and observe the result.
