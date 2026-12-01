# Route LLM Requests By Model Name

In namespace `starfleet-085-010-01-01`, the gateway `starfleet-gateway` serves the model `starfleet-small` but not `starfleet-large`. Make the pod `shuttle` reach both models through the gateway.

1. Create an `AIServiceBackend` named `model-large` that uses the schema `OpenAI` and points at the existing `Backend` `model-large`.
2. Change the `AIGatewayRoute` `starfleet-models` so that the header `x-ai-eg-model` sends `starfleet-small` to `model-small` and `starfleet-large` to `model-large`.
3. A chat request from `shuttle` through the gateway returns HTTP 200 for each model.
4. A request for a model name that has no rule does not return HTTP 200.

Do not change the model servers or their Backends, and do not create an `HTTPRoute`.
