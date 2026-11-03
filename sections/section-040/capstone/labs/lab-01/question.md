---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Design The Traffic Between Two Clusters

Solve this question on: `terminal`

You have two connected clusters, `west` and `east`. Both run the Services `probe`, `bridge` and `scout` in the namespace `starfleet` and a client Pod `shuttle`. The Services answer with their cluster name, for example `scout from east`. No Service is global.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-cap-01)"
```

Set up the traffic between the clusters as follows:

1. `probe` is a global Service in both clusters, with the default balancing over all backends.
2. `scout` is a global Service in both clusters. Clients in `west` must use `west` backends, and the Service must fail over to `east` if `west` has none. Clients in `east` keep the default balancing.
3. `bridge` is a global Service in both clusters. `west` must not offer its backends to `east`, but clients in `west` must be able to use the backends of both clusters.

When you finish, from `shuttle` in `west`: `http://probe` is answered by both clusters, `http://scout` only by `scout from west` and `http://bridge` by both clusters. From `shuttle` in `east`: `http://probe` and `http://scout` are answered by both clusters, and `http://bridge` only by `bridge from east`. Do not change the Deployments or the Pods.
