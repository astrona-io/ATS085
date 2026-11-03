---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# HTTPRoute To An InferencePool

The pool and the endpoint picker exist, but the gateway has no route to them. This part reads the `InferencePool` object field by field, creates the `HTTPRoute` that makes the pool a backend, and then checks that requests flow. It also shows where to look when they do not.

## Read the pool

The `InferencePool` has three fields that matter. Read the object from the playground.

<!-- astrona:playground:renew -->

```sh
kubectl -n starfleet get inferencepool llama-pool -o yaml
```

The field `spec.selector.matchLabels` selects the model server pods by label. In the playground it is `app: llama-pool`. The field `spec.targetPorts` lists the port that the model servers listen on, here 8000. The field `spec.endpointPickerRef` names the endpoint picker: its `name` is the Service `llama-pool-epp`, its `kind` is `Service`, and its `port.number` is 9002.

The status of the pool lists the gateways that use it and says whether each one accepted the pool. Before you create a route, the list is empty because no gateway refers to the pool.

```mermaid
flowchart TB
    R["HTTPRoute"] -->|"backendRef kind: InferencePool"| P["InferencePool"]
    P -->|"selector: app llama-pool"| M["3 model server pods"]
    P -->|"endpointPickerRef"| E["Service: llama-pool-epp"]
```

The diagram shows that the route points at the pool, and the pool points at both the pods and the endpoint picker.

## Create the route

An `HTTPRoute` can use an `InferencePool` as a backend because a backend reference has a group and a kind. The group is `inference.networking.k8s.io` and the kind is `InferencePool`. Without both fields the reference means a Kubernetes Service in the core group, and the lookup fails.

Save this as `httproute-llama-pool.yaml`:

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

The route has no host and matches every path. The `timeouts.request` field raises the request timeout to 120 seconds because model answers are slow. Then check that the gateway accepted the route and resolved the pool.

```sh
kubectl -n starfleet get httproute llama-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

The conditions `Accepted` and `ResolvedRefs` must both be `True`. `ResolvedRefs` is the one that fails when the backend reference has a wrong group or kind, or when the pool does not exist.

## Send requests through the pool

Find the gateway Service, as before, and send a chat request.

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec shuttle -- curl -s -i -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

The status line must be `HTTP/1.1 200 OK`. The request travelled to the gateway, the gateway asked the endpoint picker, and the picker returned one of the three pods. Now send several requests in a loop and read the log of the endpoint picker to see its decisions.

```sh
for i in 1 2 3 4 5 6; do kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions; done
kubectl -n starfleet logs deployment/llama-pool-epp --tail=20
```

The log shows the picker handling requests. The exact fields depend on the version of the picker, so read them rather than expecting a fixed format.

## Where the data path differs from a Service

With an ordinary Service backend, the gateway picks from the endpoints of the Service by its own rule, for example round robin. With a pool backend the gateway skips that rule. It uses the address that the endpoint picker returned, and the connection goes straight to the pod. This is also why the pool needs the gateway to support the extension: a gateway without the filter would not know what to do with the `InferencePool` kind.

In this stack, Envoy Gateway watches the `InferencePool` kind because the Helm values list it as a backend resource, and Envoy AI Gateway adds the external processing configuration that talks to the picker. If the `ResolvedRefs` condition stays false even though the pool exists, check that these Helm values were applied.

## Debugging an inference route

Work from the outside in. First check the route conditions as shown above. Then check that the pool selects pods with `kubectl -n starfleet get pods -l app=llama-pool`. Then check the endpoint picker: its pod must be ready, and its log must not show permission errors. The picker needs permission to read pods and pools, and the manifests in the playground grant it with a Role and a RoleBinding. A missing permission shows in the log as a forbidden error. Last, check the status code: a `5xx` from the gateway with a healthy picker often means the chosen pod is not ready.

## What to remember

An `InferencePool` selects the model server pods, names their port and references the endpoint picker Service. An `HTTPRoute` uses it as a backend with the group `inference.networking.k8s.io` and the kind `InferencePool`. The route status conditions `Accepted` and `ResolvedRefs` show whether the gateway understood the route. The gateway then forwards each request to the pod that the endpoint picker chose. This completes the path from a client to a model server that is chosen by its load.

## Common pitfalls

> [!WARNING]
> Leaving out `group` and `kind` in the backend reference makes it a Service reference, and `ResolvedRefs` turns false. Also check the timeout: the default route timeout is too short for long generations, so set `timeouts.request` on the rule. A `200` from one request does not prove that the picker works, because a single request goes to some pod anyway. Read the picker log to confirm that it took part.
