# Serve Two Models And A Pool Through One Gateway — Solution

You solve this lab with three objects: an `AIServiceBackend`, a changed `AIGatewayRoute` and an `HTTPRoute`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-010-cap-01 get backend,aiservicebackend,aigatewayroute,httproute,inferencepool
kubectl -n starfleet-085-010-cap-01 get aigatewayroute starfleet-models -o yaml
```

Both `Backend` objects exist, but only `model-small` has an `AIServiceBackend`. The route has one rule, and the pool has no route.

## Step 2: describe the large model (check `large-backend`)

An `AIGatewayRoute` sends requests to `AIServiceBackend` objects, not straight to a `Backend`. The `AIServiceBackend` names the API schema of the model server and points at the `Backend` that holds its address. Save this as `aiservicebackend-model-large.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: AIServiceBackend
metadata:
  name: model-large
  namespace: starfleet-085-010-cap-01
spec:
  schema:
    name: OpenAI
  backendRef:
    name: model-large
    kind: Backend
    group: gateway.envoyproxy.io
```

## Step 3: add the rule for the large model (check `models-route`)

The AI gateway copies the `model` field of the request body into the header `x-ai-eg-model`. Add a rule for `starfleet-large` and keep the rule for `starfleet-small`. Save this as `aigatewayroute-starfleet-models.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: AIGatewayRoute
metadata:
  name: starfleet-models
  namespace: starfleet-085-010-cap-01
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

Apply both:

```sh
kubectl apply -f aiservicebackend-model-large.yaml
kubectl apply -f aigatewayroute-starfleet-models.yaml
```

## Step 4: route the pool by host name (check `pool-route-spec`)

The `AIGatewayRoute` accepts any host name. The host name `pool.starfleet.test` is more specific, so the gateway sends requests for that host to `pool-route` and everything else to the model route. The backend reference needs the group `inference.networking.k8s.io` and the kind `InferencePool`. Save this as `httproute-pool-route.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: pool-route
  namespace: starfleet-085-010-cap-01
spec:
  parentRefs:
  - name: starfleet-gateway
  hostnames:
  - pool.starfleet.test
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /
    backendRefs:
    - group: inference.networking.k8s.io
      kind: InferencePool
      name: llama-pool
    timeouts:
      request: 120s
```

Apply it:

```sh
kubectl apply -f httproute-pool-route.yaml
```

## Step 5: read the route status (check `pool-route-accepted`)

```sh
kubectl -n starfleet-085-010-cap-01 get httproute pool-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

The output must include `Accepted=True` and `ResolvedRefs=True`. The status can take a few seconds to appear.

## Step 6: test the models (check `models-answer`)

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet-085-010-cap-01 get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
for model in starfleet-small starfleet-large unknown-model; do
  kubectl -n starfleet-085-010-cap-01 exec shuttle -- curl -s -o /dev/null -w "$model %{http_code}\n" \
    -H 'Content-Type: application/json' \
    -d "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" \
    "http://$GATEWAY_SERVICE.starfleet-085-010-cap-01:80/v1/chat/completions"
done
```

The two real models must print `200`, and `unknown-model` must print another code.

## Step 7: test the pool (check `pool-answers`)

```sh
kubectl -n starfleet-085-010-cap-01 exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' \
  -H 'Host: pool.starfleet.test' -H 'Content-Type: application/json' \
  -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' \
  "http://$GATEWAY_SERVICE.starfleet-085-010-cap-01:80/v1/chat/completions"
```

The command must print `200`. If the route is accepted and the request still fails, read the log of `llama-pool-epp`.

## Step 8: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Applying the `AIGatewayRoute` replaces its whole rule list. Keep the rule for `starfleet-small`.
>
> Without the host name, `pool-route` competes with the model route for the same requests. Keep `hostnames` on `pool-route` and send the `Host` header when you test it.
>
> A backend reference without `group` and `kind` means a Service, and `ResolvedRefs` stays `False`.
