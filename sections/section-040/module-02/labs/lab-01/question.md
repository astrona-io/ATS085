---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Prefer Local Backends And Stop Offering One Service

Solve this question on: `terminal`

You have two connected clusters, `west` and `east`. In both, the Services `probe`, `bridge` and `scout` in the namespace `starfleet` are global. They answer with their cluster name, for example `scout from west`. Today every client sees the backends of both clusters.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-02-01)"
```

Change only the Services in `west`:

1. The Service `scout` must prefer its local backends: clients in `west` must be answered by `west` backends, and the Service must fail over to `east` if no local backend remains.
2. The Service `bridge` must stop offering the backends of `west` to the other clusters, but clients in `west` must still be able to use the backends of both clusters.

When you finish, `http://scout` from `shuttle` in `west` must be answered only by `scout from west`. `http://bridge` from `shuttle` in `east` must be answered only by `bridge from east`, and `http://bridge` from `shuttle` in `west` must be answered by both clusters. The Service `probe` and every Service in `east` must stay as they are, and all Services must stay global.
