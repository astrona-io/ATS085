# Add Token Costs And A Provider Credential — Solution

You solve this lab with one change to the route and one new policy. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-010-01-02 get aigatewayroute starfleet-models -o yaml
kubectl -n starfleet-085-010-01-02 get aiservicebackend,secret,backendsecuritypolicy
```

The route has one rule and no cost entry. Both `AIServiceBackend` objects and the Secret exist, and no policy does.

## Step 2: add the rule for the large model (check `large-rule`)

The AI gateway copies the `model` field of the request body into the header `x-ai-eg-model`. A second rule that matches `starfleet-large` sends those requests to the `AIServiceBackend` `model-large`.

## Step 3: record the total token count (check `cost-total-token`)

`llmRequestCosts` sits at the top of the route's `spec`, next to `rules`. Each entry reads one number from the model's answer and stores it in dynamic metadata under `metadataKey`. The type `TotalToken` stores input plus output tokens. A rate limit policy can then use that key as the cost of a request.

Save the route with both changes as `aigatewayroute-starfleet-models.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: AIGatewayRoute
metadata:
  name: starfleet-models
  namespace: starfleet-085-010-01-02
spec:
  parentRefs:
  - name: starfleet-gateway
    kind: Gateway
    group: gateway.networking.k8s.io
  llmRequestCosts:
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

## Step 4: give the provider key to the large model (check `security-policy`)

A `BackendSecurityPolicy` tells the gateway how to sign in to a provider. With type `APIKey`, the gateway reads the key `apiKey` of the Secret and sends it with every request to the targets. The target is the `AIServiceBackend`, not the `Backend` or the Service.

Save this as `backendsecuritypolicy-model-large.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: BackendSecurityPolicy
metadata:
  name: model-large-key
  namespace: starfleet-085-010-01-02
spec:
  type: APIKey
  apiKey:
    secretRef:
      name: model-large-key
  targetRefs:
  - group: aigateway.envoyproxy.io
    kind: AIServiceBackend
    name: model-large
```

Apply it:

```sh
kubectl apply -f backendsecuritypolicy-model-large.yaml
```

## Step 5: test both models (check `both-models-answer`)

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet-085-010-01-02 get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
for model in starfleet-small starfleet-large; do
  kubectl -n starfleet-085-010-01-02 exec shuttle -- curl -s -o /dev/null -w "$model %{http_code}\n" \
    -H 'Content-Type: application/json' \
    -d "{\"model\":\"$model\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" \
    "http://$GATEWAY_SERVICE.starfleet-085-010-01-02:80/v1/chat/completions"
done
```

Both lines must end in `200`. Envoy can need a few seconds to load a changed route, so repeat the loop once if a model fails.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Applying the route replaces its whole rule list. Keep the rule for `starfleet-small`, or that model stops working.
>
> Put `llmRequestCosts` under `spec`, not inside a rule. The metadata key must be exactly `llm_total_token`.
>
> The policy's `targetRefs` entry needs the group `aigateway.envoyproxy.io` and the kind `AIServiceBackend`. A policy that targets the `Backend` does not attach.
