---
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Prerequisites

Use a host shell with astrona and kubectl.

Use a host shell with this lab's private kubeconfig. A kubeconfig is the file that tells kubectl, the Kubernetes command-line tool, which cluster to use and with which credentials. This lab runs in its own cluster, separate from the playground.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-cap-01)"
test "$(kubectl config current-context)" = "kind-astro-ats-085-lab-030-cap-01" || exit 1
```

Keep this connection for the whole task. Every script of the lab refuses to run against another context.

The cluster runs Kubernetes v1.37.0 with Cilium 1.21.0-pre.4 in place of kube-proxy. The egress gateway is switched on with the Helm values `egressGateway.enabled=true` and `bpf.masquerade=true`. It has two worker nodes: `<cluster>-worker` is the gateway candidate and `<cluster>-worker2` runs the example Pods.
