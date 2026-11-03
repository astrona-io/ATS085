---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Route Requests With An HTTPRoute: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-01-01)"
```

## Step 1: Read the gateway

```sh
kubectl -n starfleet get gateway starfleet-gateway
kubectl -n starfleet get svc
```

The gateway must have an address. The route attaches to it by name.

## Step 2: Write the route

Save this as `httproute-scout.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-route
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
    - name: scout-v1
      port: 80
  - matches:
    - path:
        type: PathPrefix
        value: /canary
    backendRefs:
    - name: scout-v2
      port: 80
  - matches:
    - headers:
      - name: x-team
        value: bridge
    backendRefs:
    - name: scout-v2
      port: 80
```

Apply it:

```sh
kubectl apply -f httproute-scout.yaml
```

## Step 3: Check

```sh
kubectl -n starfleet get httproute scout-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -s http://$GATEWAY_ADDRESS/
kubectl -n starfleet exec shuttle -- curl -s http://$GATEWAY_ADDRESS/canary
kubectl -n starfleet exec shuttle -- curl -s -H 'x-team: bridge' http://$GATEWAY_ADDRESS/
```

The conditions must be `True`, and the answers must be `scout v1`, `scout v2` and `scout v2`. The proxy needs a few seconds to load a new route, so repeat a request that returns `404`. Submit with `astrona submit -c sections/section-020/module-01/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-020-01-01`.

## Common pitfalls

> [!WARNING]
> A backend reference needs the Service port 80, not the container port 5678. The header value is case sensitive. A `404` right after you apply the route usually means the proxy has not loaded it yet.
