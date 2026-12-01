# Publish A Gateway And Route Requests By Path — Solution

You solve this lab with a pool and an HTTPRoute. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-020-01-03 get gateway,httproute,services
kubectl get ciliumloadbalancerippools
```

The Gateway shows no address. Among the Services is one of type `LoadBalancer` that Cilium created for the Gateway; its external address is `<pending>`. No pool and no HTTPRoute exist, and the Gateway reports `Programmed` as `False`.

## Step 2: create the pool (check `pool-spec`)

The Gateway's address comes from its `LoadBalancer` Service, and that Service needs a pool. A pool without `serviceSelector` serves every Service.

Save this as `ciliumloadbalancerippool-starfleet-pool.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: starfleet-pool
spec:
  blocks:
  - start: 192.168.250.200
    stop: 192.168.250.220
```

Apply it:

```sh
kubectl apply -f ciliumloadbalancerippool-starfleet-pool.yaml
```

## Step 3: read the Gateway address (check `gateway-has-address`)

Cilium copies the address of the Service into the status of the Gateway, and the Gateway becomes `Programmed`:

```sh
kubectl -n starfleet-085-020-01-03 get gateway starfleet-gateway
```

After a few seconds the `ADDRESS` column shows an address from the block and the `PROGRAMMED` column shows `True`.

## Step 4: attach the route (check `route-accepted`)

An HTTPRoute attaches to a Gateway through `parentRefs`. Rules are matched by the most specific path, so the `/v2` rule wins over the rule without a match, which catches everything else.

Save this as `httproute-scout-route.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-route
  namespace: starfleet-085-020-01-03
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

Apply it and read its conditions:

```sh
kubectl apply -f httproute-scout-route.yaml
kubectl -n starfleet-085-020-01-03 get httproute scout-route -o jsonpath='{range .status.parents[*].conditions[*]}{.type}={.status}{"\n"}{end}'
```

The output lists `Accepted=True` and `ResolvedRefs=True`.

## Step 5: test the default rule (check `default-goes-to-v1`)

```sh
ADDRESS=$(kubectl -n starfleet-085-020-01-03 get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet-085-020-01-03 exec shuttle -- curl -s -m 5 "http://$ADDRESS/"
```

The second command prints `scout v1`. The proxy needs a few seconds to load a new route, so try again if the first answer is empty.

## Step 6: test the `/v2` rule (check `v2-path-goes-to-v2`)

```sh
kubectl -n starfleet-085-020-01-03 exec shuttle -- curl -s -m 5 "http://$ADDRESS/v2"
```

The command prints `scout v2`.

## Step 7: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> The task asks for a pool without a selector. A `serviceSelector` that does not match the Gateway's Service leaves the Gateway without an address.
>
> A route whose `parentRefs` names another gateway, or whose `backendRefs` has no `port`, is not attached or does not resolve.
>
> The HTTPRoute must live in the Gateway's namespace: the listener accepts routes only from the same namespace.
>
> Do not edit the `LoadBalancer` Service of the Gateway. Cilium owns it and writes it back.
