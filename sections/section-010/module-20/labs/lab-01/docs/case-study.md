---
exam_objectives:
- Optimizing LLM Traffic
---
# Starting Environment

The namespace `starfleet-085-010-02-01` runs the Deployment `llama-pool`: three simulated model servers for the model `starfleet-llama` on port 8000, with the label `app: llama-pool`. The `InferencePool` `llama-pool` selects them and names the endpoint picker Service `llama-pool-epp` on port 9002. The Deployment `llama-pool-epp` runs the llm-d endpoint picker with its configuration in the ConfigMap `llama-pool-epp-plugins`.

The Gateway `starfleet-gateway` listens for HTTP on port 80 and has no route. No Service selects the model servers. The pod `shuttle` has `curl` and acts as the client.
