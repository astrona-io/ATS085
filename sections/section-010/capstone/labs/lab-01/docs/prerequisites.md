---
exam_objectives:
- Optimizing LLM Traffic
---
# Prerequisites

Use a host shell with astrona, kubectl and helm. The lab needs a container engine that kind can use (Podman or Docker) with about 4 GiB of free memory.

Use a host shell with this lab's private kubeconfig. A kubeconfig is the file that tells kubectl, the Kubernetes command-line tool, which cluster to use and with which credentials. This lab runs in its own cluster, separate from the playground.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-cap-01)"
test "$(kubectl config current-context)" = "kind-astro-ats-085-lab-010-cap-01" || exit 1
```

Keep this connection for the whole task. Every script of the lab refuses to run against another context.

The cluster is a kind cluster with Kubernetes v1.37.0. It runs Envoy Gateway v1.10.0 and Envoy AI Gateway v1.3.0, installed with Helm, with the Gateway API Inference Extension CRDs v1.6.2, the llm-d-router CRDs v1.0.0 and the llm-d endpoint picker v1.0.0. Simulated model servers (llm-d-inference-sim v0.4.0) stand in for real models, so no GPU is needed.
