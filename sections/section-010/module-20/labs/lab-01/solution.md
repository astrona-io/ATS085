# Serve A Model Through An InferencePool — Solution

You solve this lab with one `HTTPRoute`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-010-02-01 get inferencepool llama-pool -o yaml
kubectl -n starfleet-085-010-02-01 get deployment,service,httproute
```

The pool selects the pods labelled `app: llama-pool` and names the picker Service `llama-pool-epp`. There is no route and no Service for the model servers: the pool takes the place of that Service.

## Step 2: send every path to the pool (check `route-targets-pool`)

A `backendRefs` entry without `group` and `kind` means a Service. To use the pool, set the group `inference.networking.k8s.io` and the kind `InferencePool`. The gateway then asks the endpoint picker which model server gets each request.

## Step 3: set the request timeout (check `route-timeout`)

A model can take far longer to answer than a web page. `timeouts.request` on the rule gives each request up to 120 seconds before the gateway gives up.

Save the route as `httproute-llama-route.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: llama-route
  namespace: starfleet-085-010-02-01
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
kubectl apply -f httproute-llama-route.yaml
```

## Step 4: read the route status (check `route-accepted`)

```sh
kubectl -n starfleet-085-010-02-01 get httproute llama-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

The output must include `Accepted=True` and `ResolvedRefs=True`. The status can take a few seconds to appear.

## Step 5: test a request (check `model-answers`)

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet-085-010-02-01 get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet-085-010-02-01 exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' \
  -H 'Content-Type: application/json' \
  -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' \
  "http://$GATEWAY_SERVICE.starfleet-085-010-02-01:80/v1/chat/completions"
```

The command must print `200`. If the route is accepted and the request still fails, read the log of `llama-pool-epp` before you change the route.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> A backend reference without `group` and `kind` is a Service reference. No Service named `llama-pool` exists, so `ResolvedRefs` stays `False`.
>
> Do not create a Service for the model servers to work around the pool. The task wants the picker to choose the server.
>
> Put `timeouts` on the rule, not under `spec`.
