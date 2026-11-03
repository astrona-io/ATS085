---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Add Token Costs And A Provider Credential

Solve this question on: `terminal`

The `starfleet` namespace has a gateway and an `AIGatewayRoute` named `starfleet-models` that serves the model `starfleet-small` only. The `AIServiceBackend` `model-large` and the Secret `model-large-key` (key `apiKey`) already exist. The `model-large` server is in the namespace but the route has no rule for it.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-01-02)"
```

Change the cluster so that:

1. The route `starfleet-models` has a second rule that sends the model `starfleet-large` (header `x-ai-eg-model`) to `model-large`, and it keeps the rule for `starfleet-small`.
2. The route records the total token count of every answer in the metadata key `llm_total_token` with an `llmRequestCosts` entry of the type `TotalToken`.
3. A `BackendSecurityPolicy` of the type `APIKey` gives the Secret `model-large-key` to the `AIServiceBackend` `model-large`.

When you finish, a chat request for each model must return HTTP 200 through the gateway. Do not change the Deployments, the Backends or the Secret.
