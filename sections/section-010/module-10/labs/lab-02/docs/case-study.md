---
exam_objectives:
- Optimizing LLM Traffic
---
# Starting Environment

The namespace `starfleet-085-010-01-02` runs two simulated model servers: `model-small` serves the model `starfleet-small` and `model-large` serves `starfleet-large`, both on port 8000. Each server has an Envoy Gateway `Backend` and an `AIServiceBackend` of the same name. The Secret `model-large-key` holds a demo provider key under the key `apiKey`.

The Gateway `starfleet-gateway` listens for HTTP on port 80. The `AIGatewayRoute` `starfleet-models` has one rule, for `starfleet-small`, and no `llmRequestCosts`. No `BackendSecurityPolicy` exists. The pod `shuttle` has `curl` and acts as the client.
