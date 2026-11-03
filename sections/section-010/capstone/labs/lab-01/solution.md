---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Serve Two Models And A Pool Through One Gateway: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-cap-01)"
```

## Step 1: Add the large model

Save this as `aiservicebackend-large.yaml`:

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

Save the full route as `aigatewayroute-models.yaml`. Applying it replaces the old rule list, so it must hold both rules:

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

Apply both:

```sh
kubectl apply -f aiservicebackend-large.yaml
kubectl apply -f aigatewayroute-models.yaml
```

## Step 2: Route the pool

Save this as `httproute-pool.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: pool-route
  namespace: starfleet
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
kubectl apply -f httproute-pool.yaml
```

The host name keeps the pool route apart from the routes that the `AIGatewayRoute` creates, so the two do not compete for the same requests.

## Step 3: Check

```sh
kubectl -n starfleet get httproute pool-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
GATEWAY_SERVICE=$(kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Content-Type: application/json' -d '{"model":"starfleet-large","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: pool.starfleet.test' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

Both requests must print 200, and the route conditions `Accepted` and `ResolvedRefs` must be `True`. Wait a few seconds and repeat if a status is missing. Submit with `astrona submit -c sections/section-010/capstone/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-010-cap-01`.

## Common pitfalls

> [!WARNING]
> Applying the `AIGatewayRoute` replaces its rules, so leaving out the small rule breaks `starfleet-small`. A pool backend reference needs the group `inference.networking.k8s.io` and the kind `InferencePool`. Send the pool request with the `Host` header, or no route matches it.
