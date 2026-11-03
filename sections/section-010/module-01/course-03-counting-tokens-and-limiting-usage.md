---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Counting Tokens And Limiting Usage

A request limit of 100 requests per minute means little for a model server. One request can ask for ten words and the next can ask for a whole report, and the second costs far more graphics processing unit (GPU) time. This part shows how the gateway reads the token counts from each answer, stores them as numbers, and uses them to limit usage by the work done instead of by the number of requests.

## What a token is and where the count comes from

A token is a piece of text that a model reads or writes, usually a word or part of a word. Model servers bill and measure work in tokens. An OpenAI-compatible server returns a `usage` object in each answer with three numbers: `prompt_tokens`, `completion_tokens` and `total_tokens`. Because the `AIServiceBackend` names the schema `OpenAI`, the AI Gateway filter in Envoy knows where to find these numbers in the response body.

Send a request from the playground and read the `usage` object yourself.

<!-- astrona:playground:renew -->

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec shuttle -- curl -s -H 'Content-Type: application/json' -d '{"model":"starfleet-small","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

The answer is a JSON document. Find the `usage` field in it. The simulated server fills the field the same way a real model server does, so the gateway has numbers to read.

## Request costs

The `AIGatewayRoute` has a field `llmRequestCosts`. Each entry gives a name for a number and says where it comes from. The gateway stores the number as dynamic metadata (extra data that Envoy attaches to a request while it is processed) under the namespace `io.envoy.ai_gateway`. Later filters can read it.

The field `type` of an entry has these values:

- `InputToken` is the number of tokens in the prompt.
- `OutputToken` is the number of tokens in the answer.
- `TotalToken` is the sum of both.
- `CEL` is a Common Expression Language (CEL) expression that you write, such as `input_tokens + output_tokens * 4`, to weight the cost of answer tokens more than prompt tokens.

Save this as `aigatewayroute-starfleet-models.yaml`. It is the route from the playground with the cost entries added:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: AIGatewayRoute
metadata:
  name: starfleet-models
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
    kind: Gateway
    group: gateway.networking.k8s.io
  llmRequestCosts:
  - metadataKey: llm_input_token
    type: InputToken
  - metadataKey: llm_output_token
    type: OutputToken
  - metadataKey: llm_total_token
    type: TotalToken
  rules:
  - matches:
    - headers:
      - type: Exact
        name: x-ai-eg-model
        value: starfleet-small
    backendRefs:
    - name: model-small
```

Apply it:

```sh
kubectl apply -f aigatewayroute-starfleet-models.yaml
```

The `metadataKey` is the name under which the number is stored. The name is free, but the rate limit in the next section must use the same name.

## Limit usage by tokens

Envoy Gateway applies rate limits with the `BackendTrafficPolicy` object. A rate limit rule has `clientSelectors`, which say whose requests count together, a `limit`, and a `cost`. With a normal request limit, every request costs one. With the AI Gateway, the rule takes its cost from the metadata that the route stored.

Save this as `backendtrafficpolicy-token-limit.yaml`:

```yaml
apiVersion: gateway.envoyproxy.io/v1alpha1
kind: BackendTrafficPolicy
metadata:
  name: token-limit
  namespace: starfleet
spec:
  targetRefs:
  - group: gateway.networking.k8s.io
    kind: Gateway
    name: starfleet-gateway
  rateLimit:
    type: Global
    global:
      rules:
      - clientSelectors:
        - headers:
          - name: x-user-id
            type: Distinct
        limit:
          requests: 1000
          unit: Hour
        cost:
          request:
            from: Number
            number: 0
          response:
            from: Metadata
            metadata:
              namespace: io.envoy.ai_gateway
              key: llm_total_token
```

Apply it:

```sh
kubectl apply -f backendtrafficpolicy-token-limit.yaml
```

Read the rule as one sentence: each distinct value of the header `x-user-id` may use 1000 tokens per hour. The request cost is zero because the number of tokens is not known until the answer arrives. The response cost is the number in `llm_total_token`. The gateway subtracts it from the budget after the answer, so a user who is over the budget gets a `429` response on the next request.

```mermaid
flowchart TB
    C["client"] -->|"request"| G["Envoy"]
    G -->|"request"| M["model server"]
    M -->|"answer with usage"| G
    G -->|"llm_total_token"| R["rate limit service"]
```

The diagram shows that the cost is known only after the model server answers, and the gateway then reports it to the rate limit service.

## What the playground does and does not show

A global rate limit needs a rate limit service that Envoy Gateway runs with a Redis database for the counters. The playground does not run Redis. Check what the control plane thinks of the policy:

```sh
kubectl -n starfleet get backendtrafficpolicy token-limit -o jsonpath='{range .status.ancestors[*].conditions[*]}{.type}={.status} {.message}{"\n"}{end}'
```

Read the conditions and the message. They show whether Envoy Gateway accepted the policy. The limit is only enforced when the rate limit service is configured, so do not expect a `429` response in the playground.

## What to remember

An OpenAI-compatible answer carries token counts, and the AI Gateway filter reads them because the backend names the schema. The `llmRequestCosts` field of the `AIGatewayRoute` turns the counts into metadata with names that you choose. A `BackendTrafficPolicy` rate limit reads that metadata as the response cost, so the limit is a budget of tokens for each client instead of a count of requests. The open question is how the gateway proves to each provider that it may call it, which is the next topic.

## Common pitfalls

> [!WARNING]
> A `metadataKey` in the policy that does not match the one in `llmRequestCosts` means the cost is always zero and nothing is limited. Set the request cost to zero for token limits, because the tokens are unknown before the answer. A global limit without the rate limit service and Redis does nothing, even when the policy shows as accepted.
