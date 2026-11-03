---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Host And Path Rules

A real cluster serves several applications through one address. The Ingress rules decide which Service gets each request, by the host name in the request and by the path. This part explains the three path types, the order of matching, and the default backend, and tests them with requests.

## Hosts and paths

A rule can have a `host`. The host is compared with the `Host` header of the HTTP request, or with the server name of a TLS connection. A rule without a host matches every request. The host can have a wildcard in the first label, such as `*.starfleet.test`, which matches one label only.

Each rule lists paths. A path has a `path` string, a `pathType` and a `backend`. The `pathType` has three values:

- `Exact` matches only the same path. `/status` matches `/status`, and it does not match `/status/` or `/status/1`.
- `Prefix` matches by path elements, split at `/`. The prefix `/api` matches `/api` and `/api/v1`, and it does not match `/apis`.
- `ImplementationSpecific` lets the controller decide. Cilium treats it like a regular expression match for the path in the Envoy route, so avoid it unless you need that behaviour.

When several paths match, the longest match wins. An `Exact` match wins over a `Prefix` match of the same length.

## Write rules for two Services

Save this as `ingress-scout-paths.yaml`:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: scout
  namespace: starfleet
spec:
  ingressClassName: cilium
  defaultBackend:
    service:
      name: scout-v1
      port:
        number: 80
  rules:
  - host: scout.starfleet.test
    http:
      paths:
      - path: /v2
        pathType: Prefix
        backend:
          service:
            name: scout-v2
            port:
              number: 80
      - path: /v1
        pathType: Prefix
        backend:
          service:
            name: scout-v1
            port:
              number: 80
```

Apply it:

<!-- astrona:playground:renew -->

```sh
kubectl apply -f ingress-scout-paths.yaml
```

The Ingress now has a default backend, and it has a host rule with two paths. Requests for another host, or for a path that no rule matches, go to the default backend. Then read the address and test:

```sh
INGRESS_ADDRESS=$(kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet exec shuttle -- curl -s -H 'Host: scout.starfleet.test' http://$INGRESS_ADDRESS/v2
kubectl -n starfleet exec shuttle -- curl -s -H 'Host: scout.starfleet.test' http://$INGRESS_ADDRESS/v1
kubectl -n starfleet exec shuttle -- curl -s -H 'Host: other.starfleet.test' http://$INGRESS_ADDRESS/v2
```

The first request returns `scout v2`, and the second returns `scout v1`. The third uses a host that no rule names, so the default backend answers with `scout v1`.

## The path is not rewritten

An Ingress passes the path to the backend unchanged. A request for `/v2` reaches `scout-v2` with the path `/v2`. The application must serve that path. The standard Ingress object has no field to strip the prefix. Some controllers add annotations for it, and the Gateway API has a `URLRewrite` filter for it. The `http-echo` server in the playground answers every path, so you do not notice the problem here.

## Several Ingresses and one address

In `dedicated` mode, each Ingress gets its own address. With the annotation `ingress.cilium.io/loadbalancer-mode: shared`, the Ingress uses the common shared Service, and several Ingresses use one address. The shared Service is `cilium-ingress` in the namespace `kube-system`. The rules of all shared Ingresses merge in one Envoy configuration, so two Ingresses must not claim the same host and path. Cilium also supports the annotation `ingress.cilium.io/service-type` to change the Service type, for example to `NodePort`.

```mermaid
flowchart TB
    R["request"] --> H{"host matches?"}
    H -->|"yes"| P{"path matches?"}
    H -->|"no"| D["default backend"]
    P -->|"yes"| B["rule backend"]
    P -->|"no"| D
```

The diagram shows the decision for one request: host, then path, then the default backend.

## What to remember

Ingress rules match the host first and the path second. `Exact` matches one path, `Prefix` matches whole path elements, and the longest match wins. A default backend catches the requests that no rule matches. The path reaches the backend unchanged. Dedicated mode gives each Ingress an address, and shared mode merges Ingresses behind one. Encryption is the missing piece for a real edge, which the next part adds.

## Common pitfalls

> [!WARNING]
> A `Prefix` of `/api/` with a trailing slash behaves in the same way as `/api` for elements, but mixing the two in different rules confuses reviews. Without a default backend, an unmatched request gets a `404` from the proxy. Two shared Ingresses with the same host and path conflict.
