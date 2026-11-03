---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# TLS On A Gateway Listener

Traffic that leaves the cluster over plain HTTP can be read and changed on the way. A gateway that exposes services to outside clients must offer HTTPS. This part shows how a Gateway listener ends Transport Layer Security (TLS) with a certificate from a Secret, how an `HTTPRoute` uses the listener, and how a `ReferenceGrant` lets a Gateway read a Secret from another namespace.

## What the listener does

TLS termination means that the gateway decrypts the connection from the client and forwards the request inside the cluster, usually as plain HTTP. The gateway needs a certificate and a private key for the host name of the client request. A Kubernetes Secret of the type `kubernetes.io/tls` stores both under the keys `tls.crt` and `tls.key`.

A Gateway listener has `protocol: HTTPS`, a `hostname` and a `tls` block. The block has `mode: Terminate` and `certificateRefs` that name the Secret. In Cilium, the Cilium Envoy proxy on each node serves the listener with that certificate.

## Create a certificate and a Secret

For the exercise, create a self-signed certificate for `scout.starfleet.test`. A self-signed certificate is one that the owner signs with its own key, so clients do not trust it by default. Work in the playground.

<!-- astrona:playground:renew -->

```sh
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=scout.starfleet.test" -addext "subjectAltName=DNS:scout.starfleet.test" -keyout scout.key -out scout.crt
kubectl -n starfleet create secret tls scout-tls --cert=scout.crt --key=scout.key
kubectl -n starfleet get secret scout-tls
```

The Secret `scout-tls` is now in the namespace `starfleet`, next to the Gateway.

## Add an HTTPS listener

A Gateway lists its listeners in one field, so write the whole object again with the new listener added. Save this as `gateway-starfleet-https.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: starfleet-gateway
  namespace: starfleet
spec:
  gatewayClassName: cilium
  listeners:
  - name: http
    protocol: HTTP
    port: 80
    allowedRoutes:
      namespaces:
        from: Same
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

```sh
kubectl apply -f gateway-starfleet-https.yaml
```

Then check the listener status. Each listener has its own conditions.

```sh
kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{range .status.listeners[*]}{.name}: {range .conditions[*]}{.type}={.status} {end}{"\n"}{end}'
```

The listener `https` must have `Programmed=True` and `ResolvedRefs=True`. `ResolvedRefs` is `False` when the Secret does not exist, has the wrong type, or sits in another namespace without a grant.

## Attach a route to the listener

An `HTTPRoute` chooses a listener with `sectionName` in `parentRefs`. Without it, the route attaches to every listener that allows it. Save this as `httproute-scout-https.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-https
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
    sectionName: https
  hostnames:
  - scout.starfleet.test
  rules:
  - backendRefs:
    - name: scout-v1
      port: 80
```

Apply it:

```sh
kubectl apply -f httproute-scout-https.yaml
```

Send a request from the client pod. The `--resolve` option of curl maps the host name to the gateway address without DNS, and `-k` accepts the self-signed certificate.

```sh
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -sk --resolve scout.starfleet.test:443:$GATEWAY_ADDRESS https://scout.starfleet.test/
```

The answer is `scout v1`. The client talked TLS to the gateway, and the gateway talked plain HTTP to the `scout-v1` Service.

```mermaid
flowchart LR
    C["client"] -->|"HTTPS, SNI scout.starfleet.test"| G["Cilium Envoy"]
    G -->|"HTTP"| S["Service: scout-v1"]
```

The diagram shows where TLS ends: at the gateway proxy, before the Service.

## Certificates in another namespace

A Gateway can only read Secrets in its own namespace. To use a Secret from another namespace, the owner of the Secret creates a `ReferenceGrant` in the namespace of the Secret. The grant names the namespace and kind that may refer to it (`from`) and the kind of object it allows (`to`). Without the grant, the listener reports `ResolvedRefs=False` with the reason `RefNotPermitted`.

The `ReferenceGrant` is how Gateway API keeps one team from reading the Secrets of another team. The same object also governs routes that send traffic to a Service in another namespace.

## What to remember

An HTTPS listener with `tls.mode: Terminate` and a `certificateRefs` Secret ends TLS at the gateway. The Secret holds `tls.crt` and `tls.key`, and the host name of the listener must match the certificate. Routes pick the listener with `sectionName`, and the listener status shows whether the Secret resolved. A `ReferenceGrant` allows a reference across namespaces. The gateway can also change the requests it forwards, which the next part covers.

## Common pitfalls

> [!WARNING]
> A certificate whose name does not match the `hostname` of the listener makes clients reject the connection. A Secret of the wrong type, or without both keys, leaves `ResolvedRefs` false. Rewriting a Gateway with `kubectl apply` of only the new listener removes the old listeners, so always keep the full list.
