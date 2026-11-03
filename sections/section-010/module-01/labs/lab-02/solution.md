---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Add Token Costs And A Provider Credential: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-01-02)"
```

## Step 1: Read the start state

```sh
kubectl -n starfleet get aigatewayroute,aiservicebackend,backendsecuritypolicy
kubectl -n starfleet get secret model-large-key
```

The route and the backend `model-large` exist, and no policy exists.

## Step 2: Update the route

Save this as `aigatewayroute-starfleet-models.yaml`:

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

## Step 3: Add the credential policy

Save this as `backendsecuritypolicy-model-large.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: BackendSecurityPolicy
metadata:
  name: model-large-key
  namespace: starfleet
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

## Step 4: Check

```sh
kubectl -n starfleet get aigatewayroute starfleet-models -o jsonpath='{.spec.llmRequestCosts}'
kubectl -n starfleet get backendsecuritypolicy model-large-key
```

The cost entry and the policy exist. Send a chat request for each model from the `shuttle` pod, and expect HTTP 200 for both. The gateway needs a few seconds to load the new route.

Submit with `astrona submit -c sections/section-010/module-01/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-010-01-02`.

## Common pitfalls

> [!WARNING]
> The `targetRefs` kind must be `AIServiceBackend`, not the Service or the Backend. The Secret must have the key `apiKey` and live in the same namespace as the policy. Applying a route without the first rule removes the model `starfleet-small`.
