---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Route Requests With An Ingress: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-04-01)"
```

## Step 1: Check the class

```sh
kubectl get ingressclass
kubectl -n starfleet get svc
```

The class `cilium` must exist. The Ingress selects it with `ingressClassName`.

## Step 2: Write the Ingress

Save this as `ingress-scout.yaml`:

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

```sh
kubectl apply -f ingress-scout.yaml
```

## Step 3: Check

```sh
kubectl -n starfleet get ingress scout
INGRESS_ADDRESS=$(kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet exec shuttle -- curl -s -H 'Host: scout.starfleet.test' http://$INGRESS_ADDRESS/v2
kubectl -n starfleet exec shuttle -- curl -s -H 'Host: scout.starfleet.test' http://$INGRESS_ADDRESS/v1
kubectl -n starfleet exec shuttle -- curl -s -H 'Host: other.starfleet.test' http://$INGRESS_ADDRESS/v2
```

The answers must be `scout v2`, `scout v1` and `scout v1`. The address appears after some seconds, and the proxy needs a few more seconds to load the rules. Submit with `astrona submit -c sections/section-020/module-04/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-020-04-01`.

## Common pitfalls

> [!WARNING]
> Without `ingressClassName: cilium` the Ingress gets no address. The host in the `Host` header must match the rule exactly. The path reaches the backend unchanged, so the test Services must answer on every path.
