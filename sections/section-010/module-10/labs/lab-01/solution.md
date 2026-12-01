# Route LLM Requests By Model Name — Solution

You solve this lab with one new `AIServiceBackend` and one change to the route. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-010-01-01 get aigatewayroute starfleet-models -o yaml
kubectl -n starfleet-085-010-01-01 get aiservicebackend,backends.gateway.envoyproxy.io
```

The route has one rule, for `starfleet-small`. Both model servers have a `Backend`, but only `model-small` has an `AIServiceBackend`.

## Step 2: create the AIServiceBackend (check `large-backend`)

Envoy AI Gateway does not send traffic to a `Backend` directly. An `AIServiceBackend` wraps the `Backend` and says which API schema the server speaks. The simulated servers speak the OpenAI chat API, so the schema is `OpenAI`.

Save this as `aiservicebackend-model-large.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: AIServiceBackend
metadata:
  name: model-large
  namespace: starfleet-085-010-01-01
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

## Step 3: add the second rule to the route (check `route-rules`)

The AI gateway reads the `model` field of the request body and copies it into the header `x-ai-eg-model`. Each rule of the route matches that header and names the `AIServiceBackend` that serves the model.

Save this as `aigatewayroute-starfleet-models.yaml`. It keeps the first rule and adds the second one:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: AIGatewayRoute
metadata:
  name: starfleet-models
  namespace: starfleet-085-010-01-01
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

## Step 4: test the models (checks `both-models-answer` and `unknown-model-refused`)

Find the Service that Envoy Gateway created for the gateway, then send one request for each model and one for a model that has no rule:

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet-085-010-01-01 get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
for model in starfleet-small starfleet-large unknown-model; do
  kubectl -n starfleet-085-010-01-01 exec shuttle -- curl -s -o /dev/null -w "$model %{http_code}\n" \
    -H 'Content-Type: application/json' \
    -d "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" \
    "http://$GATEWAY_SERVICE.starfleet-085-010-01-01:80/v1/chat/completions"
done
```

The first two lines must end in `200`. The line for `unknown-model` must end in another code. Envoy can need a few seconds to load a changed route, so repeat the loop once if a model fails.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Applying the route replaces its whole rule list. Keep the rule for `starfleet-small` in the file, or that model stops working.
>
> A rule that names an `AIServiceBackend` that does not exist makes the route fail. Create the backend first, and read the route's status conditions if a request fails.
>
> Do not add a rule without a header match. It would catch every model name, and the unknown model would get an answer.
