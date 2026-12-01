---
exam_objectives:
- Optimizing LLM Traffic
---
# Starting Environment

The namespace `starfleet-085-010-cap-01` runs three kinds of simulated model servers. `model-small` serves `starfleet-small` and `model-large` serves `starfleet-large`; each has a Service and an Envoy Gateway `Backend`, and only `model-small` has an `AIServiceBackend`. The Deployment `llama-pool` runs three servers for `starfleet-llama`, which the `InferencePool` `llama-pool` selects, with the llm-d endpoint picker `llama-pool-epp`.

The Gateway `starfleet-gateway` listens for HTTP on port 80. The `AIGatewayRoute` `starfleet-models` has one rule, for `starfleet-small`, and accepts any host name. No `HTTPRoute` reaches the pool. The pod `shuttle` has `curl` and acts as the client.
