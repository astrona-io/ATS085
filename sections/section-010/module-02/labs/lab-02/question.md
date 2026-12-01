---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Set Request Priority With InferenceObjective

Solve this question on: `terminal`

The namespace `starfleet` has the `InferencePool` `llama-pool` with three simulated model servers and its endpoint picker. The `HTTPRoute` `llama-route` sends requests to the pool. Interactive chat traffic must win over bulk jobs when the servers are busy.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-02-02)"
```

Create two `InferenceObjective` objects in `starfleet`, both with the pool `llama-pool` in `poolRefs`:

1. `chat` with priority `10`.
2. `batch` with priority `-5`.

When you finish, both objects must exist with those values, the route must still be `Accepted` and `ResolvedRefs`, and a chat request for `starfleet-llama` must return HTTP 200. Do not change the pool, the endpoint picker or the route.
