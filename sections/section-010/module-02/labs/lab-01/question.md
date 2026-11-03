---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Serve A Model Through An InferencePool

Solve this question on: `terminal`

The `starfleet` namespace runs three simulated model servers for the model `starfleet-llama`, grouped in the `InferencePool` `llama-pool`. An endpoint picker runs in front of them. The gateway `starfleet-gateway` has no route yet, so the `shuttle` pod cannot use the model.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-02-01)"
```

1. Create an `HTTPRoute` named `llama-route` in `starfleet`. It attaches to the gateway `starfleet-gateway` and sends all paths to the `InferencePool` `llama-pool`.
2. Give the rule a request timeout of 120 seconds.
3. When you finish, the route must report the conditions `Accepted` and `ResolvedRefs` as `True`, and a chat request for `starfleet-llama` from `shuttle` through the gateway must return HTTP 200.

Do not change the pool, the endpoint picker or the model servers, and do not create a Service for the model servers.
