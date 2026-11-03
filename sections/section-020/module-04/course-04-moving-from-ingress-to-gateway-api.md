---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Moving From Ingress To Gateway API

Ingress mixes two jobs in one object: the platform team's job of owning the entry point and the application team's job of choosing routes. It also leaves everything advanced to annotations, which differ for each controller. The Gateway API splits the jobs and puts the advanced features into the API itself. This part maps each Ingress field to a Gateway API field and shows a migration.

## Two jobs, two kinds of object

In the Gateway API, a platform team owns a `GatewayClass` and a `Gateway`. The Gateway defines listeners: ports, protocols, host names and certificates. Application teams own routes such as `HTTPRoute`, which attach to a Gateway and say how requests reach Services. An Ingress combines the listener, the certificate and the routes in one object, so the team that owns the application also owns the entry point.

## The mapping

| Ingress | Gateway API |
| --- | --- |
| `ingressClassName: cilium` | `gatewayClassName: cilium` on a `Gateway` |
| `spec.tls` with `secretName` | A listener with `tls.certificateRefs` |
| `rules[].host` | `hostnames` of the `HTTPRoute` and `hostname` of the listener |
| `paths[].path` and `pathType` | `matches[].path` with `type` `Exact` or `PathPrefix` |
| `backend.service` | `backendRefs` with `name` and `port` |
| `defaultBackend` | A rule without matches, or a catch-all route |
| Annotations for redirects and rewrites | Filters `RequestRedirect` and `URLRewrite` |
| Annotation `loadbalancer-mode` | One Gateway per address, or shared Gateway |

The Gateway API also adds things that an Ingress cannot express: weights between backends, header matches, query parameter matches, traffic mirroring, and routes for gRPC and TLS passthrough.

## Convert the Ingress by hand

Start with the Ingress that you created in the earlier steps. Its content is a TLS host with one path to `scout-v1`. The equivalent objects are a Gateway and an HTTPRoute. Save this as `gateway-scout.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: scout-gateway
  namespace: starfleet
spec:
  gatewayClassName: cilium
  listeners:
  - name: https
    protocol: HTTPS
    port: 443
    hostname: scout.starfleet.test
    tls:
      mode: Terminate
      certificateRefs:
      - kind: Secret
        name: scout-tls
    allowedRoutes:
      namespaces:
        from: Same
```

Apply it:

<!-- astrona:playground:renew -->

```sh
kubectl apply -f gateway-scout.yaml
```

Save this as `httproute-scout-migrated.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout
  namespace: starfleet
spec:
  parentRefs:
  - name: scout-gateway
  hostnames:
  - scout.starfleet.test
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /
    backendRefs:
    - name: scout-v1
      port: 80
```

Apply it:

```sh
kubectl apply -f httproute-scout-migrated.yaml
```

Then check the new Gateway and test:

```sh
kubectl -n starfleet get gateway scout-gateway
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway scout-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -sk --resolve scout.starfleet.test:443:$GATEWAY_ADDRESS https://scout.starfleet.test/
```

The Gateway gets its own address from the pool, and the answer is `scout v1`. The Secret from the Ingress is reused. The Gateway API requires the Gateway Secret to be in the same namespace, or to have a `ReferenceGrant`.

## A migration plan

A safe migration has these steps. Create the Gateway and the routes next to the Ingress. Test them on the new address. Change DNS to the new address. Watch traffic on both until the old address is idle. Delete the Ingress. Because the new Gateway has its own address, both entry points run at the same time and nothing needs a cut-over window.

There is also a tool, `ingress2gateway`, that reads Ingress objects and prints Gateway API objects. Its output is a first draft that you check. It cannot translate annotations that have no equivalent.

```mermaid
flowchart TB
    A["Ingress and old address"] --> B["create Gateway and routes"]
    B --> C["test new address"]
    C --> D["move DNS"]
    D --> E["delete Ingress"]
```

The diagram shows the order that keeps the old entry point running until the new one is proven.

## What to remember

Ingress puts the entry point and the routes in one object and uses annotations for the rest. The Gateway API separates the platform's Gateway from the application's routes and has fields for redirects, rewrites, weights and mirroring. Each Ingress field has a counterpart: class to `gatewayClassName`, `tls` to a listener, paths to `matches`, backends to `backendRefs`. A migration runs both entry points side by side and moves DNS when the new one works.

## Common pitfalls

> [!WARNING]
> A converted route that omits the hostname matches every host of the listener. Annotation behaviour, such as timeouts and rewrites, does not convert by itself and must be written as filters. Deleting the Ingress before DNS moves drops traffic.
