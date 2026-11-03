---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Route LLM Requests By Model Name: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-01-01)"
```

## Step 1: Look at what exists

The route has a rule for the small model only. The large model has a `Backend` but no `AIServiceBackend`.

```sh
kubectl -n starfleet get aigatewayroute starfleet-models -o yaml
kubectl -n starfleet get aiservicebackend,backends.gateway.envoyproxy.io
```

## Step 2: Create the missing AIServiceBackend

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

## Step 3: Add the rule to the route

Save this as `aigatewayroute-starfleet-models.yaml`. It keeps the first rule and adds the second one.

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

## Step 4: Check the three cases

Find the gateway Service, then send a request for each model and for an unknown model.

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Content-Type: application/json' -d '{"model":"starfleet-small","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Content-Type: application/json' -d '{"model":"starfleet-large","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Content-Type: application/json' -d '{"model":"unknown-model","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

The first two commands must print 200. The third must print a status other than 200. The route can need a few seconds to reach Envoy, so repeat a command that fails once. Submit with `astrona submit -c sections/section-010/module-01/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-010-01-01`.

## Common pitfalls

> [!WARNING]
> Applying the route replaces its rule list. Keep the rule for `starfleet-small` in the file, or that model stops working. A rule that names an `AIServiceBackend` that does not exist leaves the route not accepted: read the status conditions of the route if a request fails.
