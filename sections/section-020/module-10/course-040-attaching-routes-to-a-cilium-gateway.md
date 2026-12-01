# Attaching Routes To A Cilium Gateway

A gateway with an address still answers nothing useful until a route is attached to it. This part shows how an `HTTPRoute` attaches to a Cilium gateway, how you read whether the gateway took it, and what Cilium does with it. The matching rules themselves (paths, headers, weights and filters) are taught in the course on Service networking (ATS084); this part uses one path match and does not explain the others.

## How a route finds its gateway

An `HTTPRoute` names its gateway in `spec.parentRefs`. Each entry is a parent reference: the name of a `Gateway`, and the namespace when it is not the route's own namespace. A route can name more than one parent.

The gateway decides if it accepts the route. Each listener has `allowedRoutes`, which says from which namespaces routes may attach. The playground's listener `http` has `allowedRoutes.namespaces.from: Same`, so only routes in the namespace `starfleet` can attach to it.

```mermaid
flowchart LR
    R["HTTPRoute: scout-route"] -->|"parentRefs: starfleet-gateway"| G["Gateway: starfleet-gateway"]
    G -->|"listener http, allowedRoutes: Same"| R
    R -->|"backendRefs: scout-v1, port 80"| S1["Service scout-v1"]
    R -->|"backendRefs: scout-v2, port 80"| S2["Service scout-v2"]
```

A `backendRefs` entry names a Service and its `port`. A Service reference without a port does not resolve, because the gateway does not know which Service port to use.

## What the route status tells you

The Cilium operator writes one entry under `status.parents` for each gateway the route names. Each entry has two conditions:

- `Accepted` is `True` when the gateway took the route. When it is `False`, the reason says why: `NotAllowedByListeners` (the listener does not allow routes from this namespace), `NoMatchingParent` (no listener matches the `sectionName` or port in the parent reference) or `NoMatchingListenerHostname` (the host names of route and listener do not overlap).
- `ResolvedRefs` is `True` when every backend reference points at something that exists. When it is `False`, the reason is for example `BackendNotFound` (no Service with that name), `InvalidKind` (a kind that Cilium cannot send to) or `RefNotPermitted` (a Service in another namespace without a `ReferenceGrant`).

Read both conditions with:

```sh
kubectl -n starfleet get httproute scout-route -o jsonpath='{range .status.parents[*].conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

A route without any `status.parents` entry names a gateway that does not exist, or a gateway whose class is not `cilium`: no controller has looked at it.

## What Cilium does with an accepted route

The operator translates the gateway and all its accepted routes into the `CiliumEnvoyConfig` of that gateway. The agent on each node gives the new configuration to the local Envoy proxy. This takes a few seconds, so a request sent right after `kubectl apply` can still meet the old rules.

When a request reaches the proxy, Envoy picks the rule with the most specific match. A rule without `matches` matches every path, so it catches whatever the other rules do not. If no rule matches, Envoy answers `404 Not Found`. A `503 Service Unavailable` means a rule matched but its Service has no ready pod.

## Try it

The playground route sends every request to `scout-v1`. Add a rule that sends the path prefix `/v2` to `scout-v2`.

Save this as `httproute-scout-route.yaml`:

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
        value: /v2
    backendRefs:
    - name: scout-v2
      port: 80
  - backendRefs:
    - name: scout-v1
      port: 80
```

Apply it:

```sh
kubectl apply -f httproute-scout-route.yaml
```

Then check the result:

```sh
kubectl -n starfleet get httproute scout-route -o jsonpath='{range .status.parents[*].conditions[*]}{.type}={.status}{"\n"}{end}'
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -s -m 5 "http://$GATEWAY_ADDRESS/"
kubectl -n starfleet exec shuttle -- curl -s -m 5 "http://$GATEWAY_ADDRESS/v2"
```

The route reports `Accepted=True` and `ResolvedRefs=True`. The path `/` is answered by `scout v1` and the path `/v2` by `scout v2`. If the first answer is still `scout v1` for `/v2`, wait a few seconds and send the request again.

You now know the full chain on a Cilium gateway: the pool gives the generated Service an address, the listener accepts the route, the operator writes the route into the `CiliumEnvoyConfig`, and Envoy on the node applies the rules. When a request fails, walk that chain in order: the gateway address and `Programmed`, then the route conditions, then the answer of `curl`.

## Common pitfalls

> [!WARNING]
> A route in another namespace is not accepted while the listener allows only `Same`. A `backendRefs` entry for a Service needs a `port`. Read `status.parents` before you test with `curl`: a route that is not `Accepted` never reaches the proxy, and every request then gets `404`.
