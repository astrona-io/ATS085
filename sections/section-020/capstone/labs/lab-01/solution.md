# Publish A Gateway On A Local Address — Solution

You solve this capstone with a pool, an announcement policy and an HTTPRoute. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-020-cap-01 get gateway,httproute,services
kubectl get ciliumloadbalancerippools,ciliuml2announcementpolicies
```

The Gateway shows no address. Among the Services is one of type `LoadBalancer` that Cilium created for the Gateway; its external address is `<pending>`. No pool, no policy and no HTTPRoute exist.

## Step 2: create the pool (check `pool-spec`)

The Gateway's address comes from its `LoadBalancer` Service, and that Service needs a pool. A pool without `serviceSelector` serves every Service.

Save this as `pool.yaml`:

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
kubectl apply -f pool.yaml
```

## Step 3: read the Gateway address (check `gateway-has-address`)

Cilium copies the address of the Service into the status of the Gateway:

```sh
kubectl -n starfleet-085-020-cap-01 get gateway starfleet-gateway
```

The `ADDRESS` column shows an address from the block after a few seconds.

## Step 4: announce the address (check `policy-spec`)

A policy without `serviceSelector` announces every Service that has a load balancer address.

Save this as `l2-policy.yaml`:

```yaml
apiVersion: cilium.io/v2alpha1
kind: CiliumL2AnnouncementPolicy
metadata:
  name: starfleet-l2
spec:
  interfaces:
  - ^eth[0-9]+
  loadBalancerIPs: true
```

Apply it:

```sh
kubectl apply -f l2-policy.yaml
```

## Step 5: find the lease (check `lease-exists`)

The announcement lease is named `cilium-l2announce-<namespace>-<service>`. List the leases for this namespace:

```sh
kubectl -n kube-system get leases | grep cilium-l2announce-starfleet-085-020-cap-01-
```

The line ends with the name of the Gateway's Service, and the `HOLDER` column names the node that answers for the address.

## Step 6: attach the route (check `route-accepted`)

An HTTPRoute attaches to a Gateway through `parentRefs`. Rules are matched by the most specific path, so the `/v2` rule wins over the rule without a match, which catches everything else.

Save this as `route.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-route
  namespace: starfleet-085-020-cap-01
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
kubectl apply -f route.yaml
kubectl -n starfleet-085-020-cap-01 get httproute scout-route -o jsonpath='{range .status.parents[*].conditions[*]}{.type}={.status}{"\n"}{end}'
```

The output lists `Accepted=True` and `ResolvedRefs=True`.

## Step 7: test the default rule (check `default-goes-to-v1`)

```sh
ADDRESS=$(kubectl -n starfleet-085-020-cap-01 get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet-085-020-cap-01 exec shuttle -- curl -s -m 5 "http://$ADDRESS/"
```

The second command prints `scout v1`. The proxy needs a few seconds to load a new route, so try again if the first answer is empty.

## Step 8: test the `/v2` rule (check `v2-path-goes-to-v2`)

```sh
kubectl -n starfleet-085-020-cap-01 exec shuttle -- curl -s -m 5 "http://$ADDRESS/v2"
```

The command prints `scout v2`.

## Step 9: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> The task asks for a pool and a policy without selectors. A selector that does not match the Gateway's Service leaves the Gateway without an address or without an announcement.
>
> Without `loadBalancerIPs: true` the policy announces nothing, and no lease appears.
>
> The HTTPRoute must live in the Gateway's namespace: the listener accepts routes only from the same namespace.
>
> Do not edit the `LoadBalancer` Service of the Gateway. Cilium owns it and writes it back.
