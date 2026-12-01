# Overview: Failover, Affinity And Shared Services (Playground)

This is a playground, not a lab. It starts two kind clusters (Kubernetes v1.37.0) named `west` and `east`, installs Cilium 1.21.0-pre.4 in both and connects them with Cluster Mesh. There is no task, no `astrona submit` and no pass or fail. The environment needs about 8 GiB of memory and several minutes to start.

The **Hubble UI (west)** and **Hubble UI (east)** tabs show the service map and the flows of each cluster.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The current context `kind-astro-ats-085-playground-040-02` is `west`; the `east` cluster always has the context `kind-astro-ats-085-playground-040-02-east`.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-040-02)"
```

## What is in the clusters

| Cluster | Namespace | Objects |
| --- | --- | --- |
| `west` and `east` | `starfleet` | Global Services `probe`, `bridge` and `scout`, and the client Pod `shuttle` |

## Practice tasks

- Set `service.cilium.io/affinity=local` on `scout` in `west` and repeat the requests.
- Scale the `scout` Deployment of `west` to zero and watch the answers fail over. Scale it back.
- Set `service.cilium.io/shared=false` on `bridge` in `west` and test from both clusters.
- Run `cilium-dbg service list --clustermesh-affinity` in `west`.
