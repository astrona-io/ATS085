---
exam_objectives:
- Optimizing LLM Traffic
---
# Starting Environment

The namespace `starfleet-085-010-02-02` runs the Deployment `llama-pool`: three simulated model servers for the model `starfleet-llama`. The `InferencePool` `llama-pool` selects them and uses the llm-d endpoint picker `llama-pool-epp`. The picker's Role may read `InferenceObjective` objects in the namespace.

The Gateway `starfleet-gateway` listens for HTTP on port 80, and the `HTTPRoute` `llama-route` sends every path to the pool with a request timeout of 120 seconds. No `InferenceObjective` exists, so every request has the default priority 0. The pod `shuttle` has `curl` and acts as the client.
