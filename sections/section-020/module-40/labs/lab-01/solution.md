# Route Requests With An Ingress — Solution

You solve this lab with one Ingress. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get ingressclass
kubectl -n starfleet-085-020-04-01 get services,ingress
```

The class `cilium` exists, the two Services have no external address, and there is no Ingress.

## Step 2: write the rules (check `host-rule`)

An Ingress maps a host and a path to a Service. `pathType: Prefix` matches the path and everything below it, so `/v2` also matches `/v2/status`. `defaultBackend` takes every request that no rule matches, including requests for other hosts.

Save this as `ingress.yaml`:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: scout
  namespace: starfleet-085-020-04-01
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
kubectl apply -f ingress.yaml
```

## Step 3: wait for the address (check `ingress-uses-cilium`)

`ingressClassName: cilium` hands the Ingress to Cilium. In `dedicated` mode Cilium creates a `LoadBalancer` Service for this Ingress, and the pool gives it an address:

```sh
kubectl -n starfleet-085-020-04-01 get ingress scout
```

The `ADDRESS` column fills after a few seconds.

## Step 4: test the `/v2` rule (check `v2-path`)

The proxy picks the rule by the `Host` header, so send the host name with the request:

```sh
ADDRESS=$(kubectl -n starfleet-085-020-04-01 get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet-085-020-04-01 exec shuttle -- curl -s -m 5 -H 'Host: scout.starfleet.test' "http://$ADDRESS/v2"
```

The second command prints `scout v2`. The proxy needs a few seconds to load new rules, so try again if the first answer is empty.

## Step 5: test the `/v1` rule (check `v1-path`)

```sh
kubectl -n starfleet-085-020-04-01 exec shuttle -- curl -s -m 5 -H 'Host: scout.starfleet.test' "http://$ADDRESS/v1"
```

The command prints `scout v1`.

## Step 6: test the default backend (check `default-backend`)

A request for another host matches no rule, even on the path `/v2`, so the default backend answers:

```sh
kubectl -n starfleet-085-020-04-01 exec shuttle -- curl -s -m 5 -H 'Host: other.starfleet.test' "http://$ADDRESS/v2"
```

The command prints `scout v1`.

## Step 7: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Without `ingressClassName: cilium` no controller serves the Ingress, and it never gets an address.
>
> The `Host` header must match the rule exactly. A request to the bare address without the header goes to the default backend.
>
> The path reaches the backend unchanged. The test Services answer on every path, but a real application may need the path it expects.
