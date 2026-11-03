---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Route LLM Requests By Model Name

Solve this question on: `terminal`

The `starfleet` namespace runs two simulated model servers: `model-small` serves the model `starfleet-small`, and `model-large` serves the model `starfleet-large`. The gateway `starfleet-gateway` already routes `starfleet-small`. Requests for `starfleet-large` fail. The `shuttle` pod must be able to use both models through the gateway, and it must still be refused for any other model name.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-01-01)"
```

1. Create an `AIServiceBackend` named `model-large` in `starfleet`. It uses the schema `OpenAI` and points at the existing `Backend` named `model-large`.
2. Change the `AIGatewayRoute` `starfleet-models` so that it has one rule for each model: requests with the model `starfleet-small` go to `model-small`, and requests with the model `starfleet-large` go to `model-large`. Keep the existing rule.
3. When you finish, a chat request from `shuttle` for either model must return HTTP 200, and a request for a model that is not in the route must not return 200.

Do not change the model servers and do not create an `HTTPRoute`.
