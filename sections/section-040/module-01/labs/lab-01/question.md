---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Make A Service Global In Two Clusters

Solve this question on: `terminal`

You have two connected clusters, `west` and `east`. Each has the namespace `starfleet` with the Services `probe` and `bridge`, and a client Pod `shuttle`. The Services answer with their cluster name, for example `probe from west`. No Service is global yet, and a request for `probe` from `shuttle` is always answered by the cluster it runs in.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-01-01)"
```

1. Make the Service `probe` in the namespace `starfleet` global in both clusters.
2. Leave the Service `bridge` as it is: it must stay local to each cluster.

When you finish, requests for `http://probe` from the `shuttle` Pod in `west` must be answered by both `probe from west` and `probe from east`, and the same must hold for `shuttle` in `east`. Requests for `http://bridge` must be answered only by the cluster of the client. Do not change the Deployments.
