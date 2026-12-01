# Prerequisites

- The `astrona` command-line tool, installed and working.
- A container engine that kind can use (Podman or Docker) with about 4 GiB of free memory.
- `kubectl` and `helm`.
- Basic knowledge of Pods, Deployments, Services and namespaces.

The environment starts a kind cluster (Kubernetes v1.35.0) without a network plugin, removes kube-proxy and installs Cilium 1.20.4 with Helm. Egress gateway support is switched on with the Helm values `egressGateway.enabled=true` and `bpf.masquerade=true`. The cluster has two worker nodes: the worker named `...-worker` is the gateway candidate, and the worker named `...-worker2` runs the example Pods.
