# Overview: Inference-Aware Load Balancing (Playground)

This is a playground, not a lab. It starts a fresh two-node kind cluster (Kubernetes v1.35.0) with Envoy Gateway 1.9.2, Envoy AI Gateway 1.2.0, an InferencePool of three simulated model servers and its endpoint picker. There is no task, no `astrona submit` and no pass or fail.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-010-02)"
```

## What is in the cluster

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployment `llama-pool` | Three simulated model servers for `starfleet-llama` |
| `starfleet` | InferencePool `llama-pool` | The pool, with the endpoint picker reference |
| `starfleet` | Deployment and Service `llama-pool-epp` | The endpoint picker |
| `starfleet` | Gateway `starfleet-gateway` | The listener on port 80, with no route |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |

## Practice tasks

- Read the pool with `kubectl -n starfleet get inferencepool llama-pool -o yaml`.
- Create an `HTTPRoute` that points at the pool and check its `Accepted` and `ResolvedRefs` conditions.
- Send ten requests from `shuttle` and read the log of `llama-pool-epp`.
- Scale `llama-pool` to 2 replicas and see how the pool status and the requests react.
