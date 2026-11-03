# Prerequisites

- The `astrona` command-line tool, installed and working.
- A container engine that kind can use (Podman or Docker) with about 6 GiB of free memory.
- `kubectl` and `helm`.
- Basic knowledge of Services, IP addresses and network prefixes.

The environment starts a kind cluster (Kubernetes v1.35.0) with one control plane node and two workers, without a network plugin. It removes kube-proxy and installs Cilium 1.20.4 with Helm and the BGP control plane on. A router with FRRouting runs as the Pod `frr` in the namespace `bgp`, in the host network of the node `...-worker2`. The example workloads run in the namespace `starfleet`.
