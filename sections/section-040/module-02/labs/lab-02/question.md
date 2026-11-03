---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Find Why Global Services Do Not Merge

Solve this question on: `terminal`

You have two connected clusters, `west` and `east`, and the mesh status is healthy. The Services `probe`, `scout` and `bridge` in `starfleet` should all be global. Clients report that `scout` from `west` and `bridge` from `east` only reach one cluster.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-02-02)"
```

Find why `scout` and `bridge` do not merge and fix it with the smallest change. Change only Service annotations.

When you finish, `http://scout` from `shuttle` in `west` and `http://bridge` from `shuttle` in `east` must each be answered by both clusters. The Service `probe` must stay as it is. Do not change the Deployments.
