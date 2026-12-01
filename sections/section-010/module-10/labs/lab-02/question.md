# Add Token Costs And A Provider Credential

In namespace `starfleet-085-010-01-02`, the `AIGatewayRoute` `starfleet-models` serves only the model `starfleet-small`. The `AIServiceBackend` `model-large` and the Secret `model-large-key` (key `apiKey`) already exist.

1. Add a rule to `starfleet-models` that sends the model `starfleet-large` (header `x-ai-eg-model`) to `model-large`, and keep the rule for `starfleet-small`.
2. Make the route record the total token count of every answer in the metadata key `llm_total_token`, with an `llmRequestCosts` entry of type `TotalToken`.
3. Create a `BackendSecurityPolicy` of type `APIKey` that gives the Secret `model-large-key` to the `AIServiceBackend` `model-large`.
4. A chat request from `shuttle` through the gateway returns HTTP 200 for each model.

Do not change the Deployments, the Backends, the AIServiceBackends or the Secret.
