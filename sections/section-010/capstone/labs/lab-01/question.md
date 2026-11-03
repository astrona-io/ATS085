---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Serve Two Models And A Pool Through One Gateway

Solve this question on: `terminal`

The `starfleet` namespace has one gateway, `starfleet-gateway`, and three kinds of model servers:

- `model-small` serves the model `starfleet-small`. The `AIGatewayRoute` `starfleet-models` already routes it.
- `model-large` serves the model `starfleet-large`. Its `Backend` exists, but it has no `AIServiceBackend` and no rule.
- `llama-pool` is an `InferencePool` of three servers with an endpoint picker. No route reaches it.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-cap-01)"
```

Make all three work through the same gateway:

1. Create an `AIServiceBackend` named `model-large` with the `OpenAI` schema that points at the `Backend` `model-large`.
2. Change the `AIGatewayRoute` `starfleet-models` so that the model `starfleet-large` goes to `model-large`. Keep the rule for `starfleet-small`.
3. Create an `HTTPRoute` named `pool-route` that attaches to `starfleet-gateway`, matches the host name `pool.starfleet.test` and sends all paths to the `InferencePool` `llama-pool`. Give the rule a request timeout of 120 seconds.
4. A request for a model that has no rule must still not return HTTP 200.

Do not change the pool, the endpoint picker or the model servers.
