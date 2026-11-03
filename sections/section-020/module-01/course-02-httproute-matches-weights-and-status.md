---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# HTTPRoute Matches, Weights And Status

The gateway has a listener and no rules. This part writes an `HTTPRoute` with three kinds of rule: a path match, a header match and a weighted split. It then shows how Cilium evaluates overlapping rules and how to read the route status when a request does not reach the expected backend.

## The parts of a rule

An `HTTPRoute` holds a list of `rules`. Each rule has `matches` and `backendRefs`. A request matches a rule when it matches at least one entry of `matches`. Within one entry, every condition must hold, so a path and a header in one entry mean both.

- `path` has a `type` and a `value`. The type `PathPrefix` matches the path and everything below it, `Exact` matches one path, and `RegularExpression` is implementation specific. Use `PathPrefix` for most rules.
- `headers` lists header names and values to match. A header match with type `Exact` compares the whole value.
- `backendRefs` lists Services with a `weight`. The weight is a share of the requests, and the default is 1. Cilium and the Gateway API treat weights as relative values, so 90 and 10 mean ninety percent and ten percent.

## Precedence between rules

Several rules can match one request. The Gateway API defines the order. A longer exact path wins over a shorter one. A path match wins over a rule with no path match. A rule with more header matches wins over one with fewer. If two rules tie, the rule on the route that is older wins, and then the alphabetical order of the names decides.

For this reason you do not need to order the rules by hand. A rule for the path `/canary` is more specific than a rule for the path `/`, and it wins for the requests that match it, wherever it stands in the list.

## Write the route

You will write one route with three rules. The default rule sends everything to `scout-v1`. The path rule sends `/canary` to `scout-v2`. The header rule sends requests with the header `x-team: bridge` to `scout-v2`.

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

The route has no host name, so it applies to every host that reaches the gateway. Check that Cilium accepted it:

```sh
kubectl -n starfleet get httproute scout-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

Both `Accepted` and `ResolvedRefs` must be `True`. `Accepted` says that the gateway took the route. `ResolvedRefs` says that every Service in `backendRefs` exists and that the route may use it.

## Send requests that match each rule

<!-- astrona:playground:renew -->

```sh
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -s http://$GATEWAY_ADDRESS/
kubectl -n starfleet exec shuttle -- curl -s http://$GATEWAY_ADDRESS/canary
kubectl -n starfleet exec shuttle -- curl -s -H 'x-team: bridge' http://$GATEWAY_ADDRESS/
```

The first request answers `scout v1`. The second answers `scout v2` because the path rule is more specific than the default. The third answers `scout v2` because the header rule matches, although its path is only `/`. If a new rule seems to have no effect, wait a few seconds: the operator must write the new `CiliumEnvoyConfig` and the proxy must load it.

## Split traffic by weight

A weighted split moves a share of the requests to a new version. Replace the first rule with two backends:

```yaml
  - matches:
    - path:
        type: PathPrefix
        value: /
    backendRefs:
    - name: scout-v1
      port: 80
      weight: 90
    - name: scout-v2
      port: 80
      weight: 10
```

Apply the changed file and send forty requests:

```sh
for i in $(seq 1 40); do kubectl -n starfleet exec shuttle -- curl -s http://$GATEWAY_ADDRESS/; done | sort | uniq -c
```

The count of `scout v1` must be much higher than the count of `scout v2`. The split is statistical, so a small sample does not give exactly 36 and 4. To finish a rollout, move the weights step by step until `scout-v1` has weight 0 and then remove it.

## Read the status when a rule fails

Work from the outside in. A `404` means no rule matched: compare the path and header of the request with the rules, and remember that header names are case-insensitive but values are not. A `503` means a rule matched but its backend has no ready pod: check that the Service has endpoints with `kubectl -n starfleet get endpointslices`. A timeout means the traffic did not reach the proxy: check the gateway address and the `Programmed` condition.

If the route condition `ResolvedRefs` is `False`, the reason names the cause. The reason `BackendNotFound` means that a Service name or port in `backendRefs` is wrong. The reason `RefNotPermitted` appears when a backend lives in another namespace and no `ReferenceGrant` allows the reference.

## What to remember

A route holds rules, and a rule holds matches and weighted backends. The more specific rule wins, so order in the file does not decide. Weights are relative shares. A `404` points at the rules, a `503` at the backend pods, and a timeout at the address or the proxy. The route status conditions `Accepted` and `ResolvedRefs` are the first things to read.

## Common pitfalls

> [!WARNING]
> A backend reference needs the port of the Service, not the port of the container. Setting a weight of 0 on every backend gives no valid backend and the proxy returns an error. And a header rule matches the header value exactly, so `x-team: Bridge` does not match `x-team: bridge`.
