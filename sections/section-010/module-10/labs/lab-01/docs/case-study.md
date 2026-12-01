---
exam_objectives:
- Optimizing LLM Traffic
---
# Starting Environment

The namespace `starfleet-085-010-01-01` runs two simulated model servers. The Deployment and Service `model-small` serve the model `starfleet-small`, and the Deployment and Service `model-large` serve the model `starfleet-large`, both on port 8000. Each server has an Envoy Gateway `Backend` of the same name.

The Gateway `starfleet-gateway` listens for HTTP on port 80. The `AIGatewayRoute` `starfleet-models` has one rule: requests whose `x-ai-eg-model` header is `starfleet-small` go to the `AIServiceBackend` `model-small`. No `AIServiceBackend` exists for `model-large`, so a request for `starfleet-large` fails. The pod `shuttle` has `curl` and acts as the client.
