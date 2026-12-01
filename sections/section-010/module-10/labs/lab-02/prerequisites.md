# Prerequisites

- The `astrona` command-line tool, installed and working.
- A container engine that kind can use (Podman or Docker) with about 4 GiB of free memory.
- `kubectl` and `helm`.
- Basic knowledge of Pods, Deployments, Services and namespaces.

The environment starts a two-node kind cluster (Kubernetes v1.35.0), installs the Gateway API Inference Extension custom resource definitions (v1.6.2), Envoy AI Gateway (v1.2.0) and Envoy Gateway (v1.9.2) with Helm, and creates the example workloads in the `starfleet` namespace. Simulated model servers (llm-d-inference-sim v0.4.0) replace real models, so no GPU is needed.
