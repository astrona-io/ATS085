---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Allow Only One Cluster With A Network Policy

Solve this question on: `terminal`

You have two connected clusters, `west` and `east`. In both, the Service `probe` in `starfleet` is global and answers with its cluster name, for example `probe from west`. The client Pod `shuttle` runs in both clusters. Only the clients of `west` may call `probe`, in both clusters.

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-01-02)"
```

Create a `CiliumNetworkPolicy` named `probe-from-west` in the namespace `starfleet` of **both** clusters. It selects the Pods with the label `app=probe`, and it allows ingress only from the Pods with the label `app=shuttle` in the cluster `west`, which the label `io.cilium.k8s.policy.cluster` identifies.

When you finish, requests for `http://probe` from `shuttle` in `west` must be answered by both `probe from west` and `probe from east`, and requests from `shuttle` in `east` must receive no answer. Do not change the Deployments or the annotations.
