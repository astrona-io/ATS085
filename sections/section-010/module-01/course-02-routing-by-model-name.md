---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Routing By Model Name

A gateway that reads the model name from the body becomes configuration through three objects: `AIGatewayRoute`, `AIServiceBackend` and `Backend`. This part reads each object, adds a second model to a route, and then sets the buffer and timeout values that LLM traffic needs. At the end you know which object to change for each kind of fault.

## The three objects

An `AIGatewayRoute` is the AI-aware route. Like an `HTTPRoute`, it attaches to a `Gateway` through `parentRefs`. Its rules match on headers, and each rule lists backends. The special header is `x-ai-eg-model`. The AI Gateway filter sets it from the `model` field of the body before routing runs, so a rule with `x-ai-eg-model: starfleet-small` matches the requests for that model.

An `AIServiceBackend` describes one backend that speaks an AI API. Its `schema` names the API format. The value `OpenAI` means the OpenAI-compatible chat completions API. The `schema` tells the gateway how to read requests and responses, for example where to find token usage in the answer.

A `Backend` is an Envoy Gateway object that lists endpoints by fully qualified domain name (FQDN) or by IP address. An FQDN is a complete DNS name, such as `model-small.starfleet.svc.cluster.local`. The `AIServiceBackend` points at the `Backend` with `backendRef`, and the `Backend` points at the Kubernetes Service.

```mermaid
flowchart TB
    R["AIGatewayRoute"] -->|"x-ai-eg-model: starfleet-small"| A["AIServiceBackend: model-small"]
    A -->|"backendRef"| B["Backend: model-small"]
    B -->|"fqdn, port 8000"| S["Service: model-small"]
```

The diagram shows the chain from a rule to the Service: the route names the `AIServiceBackend`, which names the `Backend`, which names the Service address.

## Read the route

Read the route that the playground created. The `-o yaml` option prints the full object.

<!-- astrona:playground:renew -->

```sh
kubectl -n starfleet get aigatewayroute starfleet-models -o yaml
```

Look at `spec.rules`. Each rule has `matches` with a header match of type `Exact`, and `backendRefs` with the name of an `AIServiceBackend`. The `status` of the route tells whether the AI Gateway controller accepted it. Then read one backend and its `Backend`.

```sh
kubectl -n starfleet get aiservicebackend model-small -o yaml
kubectl -n starfleet get backends.gateway.envoyproxy.io model-small -o yaml
```

The `schema.name` is `OpenAI`, and the `Backend` lists one endpoint with the FQDN of the Service and port 8000.

## Add a second model

The route in the playground already has a rule for `starfleet-small`. The `starfleet-large` server runs and has a `Backend`, but no `AIServiceBackend` and no rule. Requests for `starfleet-large` therefore fail. Add the missing backend first.

Save this as `aiservicebackend-model-large.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: AIServiceBackend
metadata:
  name: model-large
  namespace: starfleet
spec:
  schema:
    name: OpenAI
  backendRef:
    name: model-large
    kind: Backend
    group: gateway.envoyproxy.io
```

Apply it:

```sh
kubectl apply -f aiservicebackend-model-large.yaml
```

Then add a rule to the route. A rule list is part of the route object, so write the whole route again with the new rule. Save this as `aigatewayroute-starfleet-models.yaml`:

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
  rules:
  - matches:
    - headers:
      - type: Exact
        name: x-ai-eg-model
        value: starfleet-small
    backendRefs:
    - name: model-small
  - matches:
    - headers:
      - type: Exact
        name: x-ai-eg-model
        value: starfleet-large
    backendRefs:
    - name: model-large
```

Apply it:

```sh
kubectl apply -f aigatewayroute-starfleet-models.yaml
```

Then check the result. Send a request for each model, using the gateway Service name from the shell variable `GATEWAY_SERVICE`.

```sh
kubectl -n starfleet exec shuttle -- curl -s -H 'Content-Type: application/json' -d '{"model":"starfleet-large","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Content-Type: application/json' -d '{"model":"unknown-model","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

The first request now reaches `model-large`. The second request names a model that no rule matches. The gateway has no route for it, so it does not forward the request to any backend and answers with an error status, normally `404`. This is the intended behaviour: an unknown model never reaches a server by accident.

## Settings that LLM traffic needs

The route only chooses the backend. Two more settings decide whether long requests succeed, and both belong to Envoy Gateway policy objects.

A `ClientTrafficPolicy` sets options between the client and the proxy. The playground gateway has one with `connection.bufferLimit: 50Mi`. The limit is the largest amount of request data that Envoy keeps in memory while it inspects the body. A prompt larger than the limit fails before it reaches the filter, so set the limit above the largest prompt you accept.

A `BackendTrafficPolicy` sets options between the proxy and the backend. Its `timeout.http.requestTimeout` field limits how long Envoy waits for a complete response. The default route timeout is short for LLM traffic. Raise it to the longest generation you allow. For streamed answers, the idle time between chunks matters too, and the proxy must not buffer the chunks.

```yaml
apiVersion: gateway.envoyproxy.io/v1alpha1
kind: BackendTrafficPolicy
metadata:
  name: llm-timeouts
  namespace: starfleet
spec:
  targetRefs:
  - group: gateway.networking.k8s.io
    kind: Gateway
    name: starfleet-gateway
  timeout:
    http:
      requestTimeout: 300s
```

You do not need to apply this policy to continue. It shows where the timeout belongs. Save and apply it with `kubectl apply -f` when you want to experiment, and remove it with `kubectl delete backendtrafficpolicy llm-timeouts -n starfleet`.

## Which object fixes which fault

When a request fails, the status code and the object status point to the layer. A `404` for a known model means that the route has no matching rule or that the header was not set. A `503` often means that the `Backend` points at a Service without ready pods. A request that dies after a fixed number of seconds points to a timeout policy. A request rejected for size points to the buffer limit. Check the status conditions of the route first with `kubectl -n starfleet describe aigatewayroute starfleet-models`.

## What to remember

An `AIGatewayRoute` matches the header `x-ai-eg-model`, which the AI Gateway filter fills from the body. Each rule names an `AIServiceBackend`, which names a `Backend`, which names the Service address. A model with no rule gets an error response. A buffer limit and a request timeout let large prompts and long answers through. The remaining question is what to do when one model runs on many servers and they differ in load.

## Common pitfalls

> [!WARNING]
> Applying a new `AIGatewayRoute` replaces the whole rule list. If the file lacks the rule for the first model, that model stops working. Also match the model name exactly: `starfleet-large` and `Starfleet-Large` are different values, and the header match type `Exact` is case sensitive.
