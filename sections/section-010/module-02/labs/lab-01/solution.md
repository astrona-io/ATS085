---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Serve A Model Through An InferencePool: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-02-01)"
```

## Step 1: Look at the pool

The route needs the exact name of the pool and its API group.

```sh
kubectl -n starfleet get inferencepool
kubectl -n starfleet get gateway starfleet-gateway
```

## Step 2: Create the route

A backend reference to an `InferencePool` needs the group `inference.networking.k8s.io` and the kind `InferencePool`. Save this as `httproute-llama-pool.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: llama-route
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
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
kubectl apply -f httproute-llama-pool.yaml
```

## Step 3: Check the route and a request

```sh
kubectl -n starfleet get httproute llama-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
GATEWAY_SERVICE=$(kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

Both `Accepted` and `ResolvedRefs` must print `True`, and the request must print 200. The status can need a few seconds to appear, so repeat a command that shows nothing. Submit with `astrona submit -c sections/section-010/module-02/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-010-02-01`.

## Common pitfalls

> [!WARNING]
> A backend reference without `group` and `kind` is a Service reference, and `ResolvedRefs` stays false. If the conditions are `True` and the request still fails, read the log of `llama-pool-epp` before you change the route.
