---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# TLS And Load Balancer Annotations

An edge that serves plain HTTP cannot protect passwords or session tokens. This part adds Transport Layer Security (TLS) to an Ingress with a Secret, shows how Cilium selects the certificate, and lists the annotations that change the generated load balancer Service.

## TLS in an Ingress

The `tls` field of an Ingress lists hosts and a Secret name. The Secret must have the type `kubernetes.io/tls` and the keys `tls.crt` and `tls.key`. It must be in the same namespace as the Ingress. The Envoy proxy uses the certificate for the listed hosts and ends TLS. It then sends the request to the backend Service as plain HTTP.

Create a self-signed certificate and a Secret for the host `scout.starfleet.test`.

<!-- astrona:playground:renew -->

```sh
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=scout.starfleet.test" -addext "subjectAltName=DNS:scout.starfleet.test" -keyout scout.key -out scout.crt
kubectl -n starfleet create secret tls scout-tls --cert=scout.crt --key=scout.key
```

The Secret `scout-tls` now exists. Save this as `ingress-scout-tls.yaml`:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: scout
  namespace: starfleet
spec:
  ingressClassName: cilium
  tls:
  - hosts:
    - scout.starfleet.test
    secretName: scout-tls
  rules:
  - host: scout.starfleet.test
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: scout-v1
            port:
              number: 80
```

Apply it:

```sh
kubectl apply -f ingress-scout-tls.yaml
```

Then read the address and send an HTTPS request. The option `--resolve` maps the host name to the address without DNS, and `-k` accepts the self-signed certificate:

```sh
INGRESS_ADDRESS=$(kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet exec shuttle -- curl -sk --resolve scout.starfleet.test:443:$INGRESS_ADDRESS https://scout.starfleet.test/
```

The answer is `scout v1`. To see the certificate that the proxy presented, add `-v` to the command and read the lines that start with `subject:`.

## Redirect to HTTPS

With a `tls` section, Cilium redirects HTTP requests for the same host to HTTPS by default. The proxy answers with a `301` or `308` status and a `Location` header. The annotation `ingress.cilium.io/force-ssl-redirect: "true"` makes the redirect explicit, and `"false"` turns it off. Test it:

```sh
kubectl -n starfleet exec shuttle -- curl -s -i -H 'Host: scout.starfleet.test' http://$INGRESS_ADDRESS/
```

Read the status line and the `Location` header. If the default does not redirect in your version, set the annotation and test again.

## Annotations on the Ingress

Annotations change how the generated Service is built. The most useful ones are:

- `ingress.cilium.io/loadbalancer-mode` is `dedicated` or `shared`.
- `ingress.cilium.io/service-type` sets the Service type, such as `LoadBalancer` or `NodePort`.
- `ingress.cilium.io/insecure-node-port` and `ingress.cilium.io/secure-node-port` set fixed node ports for HTTP and HTTPS in `NodePort` mode.
- `ingress.cilium.io/request-timeout` and related annotations set timeouts for the route.
- `lbipam.cilium.io/ips` and related annotations are copied to the generated Service, so the Ingress can ask for a fixed address from a pool.

An annotation on the Ingress is the only place to set these values, because the generated Service is owned by the operator. A direct edit of that Service is overwritten.

```mermaid
flowchart TB
    I["Ingress: annotations and tls"] --> O["Cilium operator"]
    O --> S["Service: cilium-ingress-scout"]
    O --> E["Envoy route and certificate"]
```

The diagram shows that the operator reads the Ingress and builds both the Service and the Envoy configuration.

## Default certificate and TLS passthrough

An Ingress can also use one default certificate for many hosts. In Cilium, the Helm value `ingressController.defaultSecretNamespace` and `ingressController.defaultSecretName` set a Secret that the proxy uses when the Ingress has no `tls` entry. The Ingress API has no passthrough mode, where the proxy forwards the encrypted bytes without opening them. That mode needs a `TLSRoute` of the Gateway API.

## What to remember

An Ingress `tls` entry names the hosts and a Secret of the type `kubernetes.io/tls` in the same namespace. The Envoy proxy ends TLS and sends plain HTTP to the Service. Cilium redirects plain HTTP to HTTPS for hosts with TLS, and annotations set the redirect, the load balancer mode, the Service type and the address request. The Ingress API cannot express every need, such as TLS passthrough or header filters, which leads to the Gateway API.

## Common pitfalls

> [!WARNING]
> A Secret in another namespace is not found, and the proxy serves no certificate for the host. A certificate name that does not match the host makes clients fail the check. Editing the generated Service by hand has no lasting effect, because the operator overwrites it.
