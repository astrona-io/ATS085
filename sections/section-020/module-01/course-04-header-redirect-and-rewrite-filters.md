---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Header, Redirect And Rewrite Filters

A route that only matches and forwards leaves out much of what a real edge needs: moving clients from HTTP to HTTPS, removing a path prefix, adding a header that the backend expects, or copying traffic to a test service. Gateway API calls these changes filters. This part shows the filters that Cilium supports and the order in which the gateway applies them.

## What a filter is

A filter is an action on a request that a rule defines. It runs after the rule matches and before the request reaches the backend. A rule lists filters in the `filters` field, and each filter has a `type` and a block with the same name as the type, for example `type: RequestHeaderModifier` and the block `requestHeaderModifier`.

The core filters are `RequestHeaderModifier`, `ResponseHeaderModifier`, `RequestRedirect`, `URLRewrite` and `RequestMirror`. They are part of the standard channel of Gateway API, so every conforming implementation supports them.

## Modify headers

A `RequestHeaderModifier` has three lists: `set` replaces or creates a header, `add` appends a value to a header, and `remove` deletes headers. Save this as `httproute-scout-headers.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-headers
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /headers
    filters:
    - type: RequestHeaderModifier
      requestHeaderModifier:
        set:
        - name: x-origin
          value: edge
        remove:
        - x-debug
    - type: URLRewrite
      urlRewrite:
        path:
          type: ReplacePrefixMatch
          replacePrefixMatch: /
    backendRefs:
    - name: scout-v1
      port: 80
```

Apply it:

<!-- astrona:playground:renew -->

```sh
kubectl apply -f httproute-scout-headers.yaml
```

The rule sets `x-origin: edge`, removes `x-debug` and rewrites the path. The `URLRewrite` filter with `ReplacePrefixMatch` replaces the matched prefix `/headers` with `/`, so the backend sees `/` instead of `/headers`. The filter can also replace the whole path with `ReplaceFullPath`, or change the host name with the `hostname` field.

Send a request and compare it with the backend answer:

```sh
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -s -H 'x-debug: 1' http://$GATEWAY_ADDRESS/headers
```

The backend `http-echo` answers with a fixed text, so the answer is `scout v1` and does not show the headers. The route status shows that the filters were accepted. Check it:

```sh
kubectl -n starfleet get httproute scout-headers -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

## Redirect a request

A `RequestRedirect` filter makes the gateway answer the client itself with a `3xx` status and a `Location` header. The request does not reach any backend, so a rule with a redirect has no `backendRefs`. Fields are `scheme`, `hostname`, `port`, `path` and `statusCode` (301 or 302).

Save this as `httproute-redirect-https.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: redirect-https
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
    sectionName: http
  hostnames:
  - scout.starfleet.test
  rules:
  - filters:
    - type: RequestRedirect
      requestRedirect:
        scheme: https
        statusCode: 301
```

Apply it:

```sh
kubectl apply -f httproute-redirect-https.yaml
```

Then check the response with `-i`, which prints the status line and the headers:

```sh
kubectl -n starfleet exec shuttle -- curl -s -i -H 'Host: scout.starfleet.test' http://$GATEWAY_ADDRESS/
```

The answer has the status `301 Moved Permanently` and a `Location` header that starts with `https://`. This is the usual way to move all plain HTTP traffic to HTTPS.

## Mirror traffic

A `RequestMirror` filter copies each request to a second backend. The client gets the answer of the main backend, and the answer of the mirror is dropped. Mirroring tests a new version with real traffic and no risk to clients.

```yaml
    filters:
    - type: RequestMirror
      requestMirror:
        backendRef:
          name: scout-v2
          port: 80
```

The snippet shows only the filter. Put it in a rule that has `scout-v1` as its backend, and the `scout-v2` pods then receive a copy of every request.

## Order of filters

Filters run in the order of the list. A path rewrite after a header change sees the changed headers. A `RequestRedirect` ends the processing, so it should be the only filter in its rule. A rule cannot combine a `RequestRedirect` filter with a `URLRewrite` filter.

## What to remember

Filters change a request after a rule matches. `RequestHeaderModifier` sets, adds or removes headers, `URLRewrite` changes the path or host before the backend, `RequestRedirect` answers with a `3xx` status and needs no backend, and `RequestMirror` copies the request to a second backend. The filters run in list order, and the route status tells whether the gateway accepted them. The module now covers listeners, rules and filters of the Gateway API.

## Common pitfalls

> [!WARNING]
> A `RequestRedirect` rule never reaches its `backendRefs`, so leave them out. A `URLRewrite` with `ReplacePrefixMatch` needs a `PathPrefix` match in the same rule. A redirect that attaches to a listener without `sectionName` can also catch the HTTPS listener and cause a redirect loop.
