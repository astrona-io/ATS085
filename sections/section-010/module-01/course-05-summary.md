---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Summary

LLM traffic is HTTP traffic with different properties. The request names its model inside the JSON body, the body can be large, the response is often a stream of server-sent events, and one request can take minutes. A gateway that only reads the host and the path cannot route such traffic by model, and a short default timeout cuts off long answers.

## What you learned

Envoy carries the traffic. Envoy Gateway implements the Gateway API and configures Envoy for each `Gateway`. Envoy AI Gateway extends that configuration with a filter that uses external processing: the filter reads the `model` field of the body and sets the header `x-ai-eg-model`, and route rules then match on that header.

An `AIGatewayRoute` holds the rules. Each rule names an `AIServiceBackend` that says which API format the backend speaks, and the `AIServiceBackend` points at a `Backend` that lists the address of the model servers. A model without a rule gets an error response, so a request for an unknown model never reaches a server. Applying a route again replaces its whole rule list.

A `ClientTrafficPolicy` sets the buffer limit that decides the largest request body the proxy accepts. A `BackendTrafficPolicy` sets the request timeout that decides how long a generation may run.

The gateway also counts the tokens of each response and uses them as the cost of a rate limit, so a client has a token budget and not a request budget. A `BackendSecurityPolicy` holds the provider key, so clients never see it. Backend references take a weight to share load and a priority to define a fallback that is used only when the primary backend is unhealthy.

- The routing key of an LLM request is the `model` field in the body.
- The header `x-ai-eg-model` carries that key to the route rules.
- Chain: `AIGatewayRoute`, `AIServiceBackend`, `Backend`, Service.
- Raise the buffer limit and the timeout for large prompts and long answers.
- `llmRequestCosts` names the token counts that the rate limit reads.
- `BackendSecurityPolicy` attaches the provider key; `weight`, `priority` and `modelNameOverride` shape the backend choice.

<!-- astrona:playground:destroy -->
