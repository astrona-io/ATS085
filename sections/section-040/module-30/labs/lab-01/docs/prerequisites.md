---
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Prerequisites

Use a host shell with `astrona`, `kubectl`, `openssl` and the Cilium command-line tool (`cilium`). The container engine that kind uses (Podman or Docker) needs about 8 GiB of free memory, because the lab starts two clusters and runs Cilium in each.

Use a host shell with this lab's private kubeconfig. A kubeconfig is the file that tells kubectl, the Kubernetes command-line tool, which cluster to use and with which credentials. This lab runs in its own clusters, separate from the playground.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-03-01)"
test "$(kubectl config current-context)" = "kind-astro-ats-085-lab-040-03-01" || exit 1
kubectl config get-contexts -o name
```

The current context is the cluster `west`. The list also shows a second context: that is the cluster `east`. Keep this connection for the whole task. Every script of the lab refuses to run against another current context.

Starting the lab takes several minutes. It creates two single-node kind clusters (Kubernetes 1.35), installs Cilium 1.20.4 in both with one shared certificate authority and the Multi-Cluster Services API support, turns on Cluster Mesh, connects the clusters and deploys the example workloads.
