# Give A Gateway A Fixed Address — Solution

You solve this lab with one new pool and one change to the Gateway. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get ciliumloadbalancerippools
kubectl -n starfleet-085-020-01-01 get gateway starfleet-gateway -o yaml
kubectl -n starfleet-085-020-01-01 get service
```

`starfleet-gateway` sits at `192.168.250.200` because `spec.infrastructure.annotations` carries `io.cilium/lb-ipam-ips`. Cilium copies that annotation to the `LoadBalancer` Service it generates for the gateway, and LB-IPAM gives the Service that address.

## Step 2: create a pool for the fixed address (check `fixed-pool`)

LB-IPAM hands out only addresses that some pool holds, and `starfleet-pool` stops at `.205`. A `/32` block holds exactly one address. Save this as `ciliumloadbalancerippool-gateway-fixed.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: gateway-fixed
spec:
  blocks:
  - cidr: 192.168.250.210/32
```

```sh
kubectl apply -f ciliumloadbalancerippool-gateway-fixed.yaml
```

A block with `start: 192.168.250.210` and `stop: 192.168.250.210` works too.

## Step 3: ask for the address in spec.addresses (check `gateway-address`)

Edit the gateway, delete the whole `infrastructure` block and add `spec.addresses`:

```sh
kubectl -n starfleet-085-020-01-01 edit gateway starfleet-gateway
```

```yaml
spec:
  gatewayClassName: cilium
  addresses:
  - type: IPAddress
    value: 192.168.250.210
  listeners:
  - name: http
    protocol: HTTP
    port: 80
    allowedRoutes:
      namespaces:
        from: Same
```

The annotation must go. While it is set, Cilium ignores `spec.addresses` and keeps asking for `.200`.

## Step 4: wait for the gateway (check `gateway-programmed`)

```sh
kubectl -n starfleet-085-020-01-01 wait --for=condition=Programmed gateway/starfleet-gateway --timeout=120s
kubectl -n starfleet-085-020-01-01 get gateway starfleet-gateway -o jsonpath='{.status.addresses}{"\n"}'
kubectl -n starfleet-085-020-01-01 get service
```

`status.addresses` and the `EXTERNAL-IP` of the gateway's `LoadBalancer` Service must both show `192.168.250.210`. If the Service stays `<pending>`, read its conditions with `kubectl describe`: the condition `io.cilium/lb-ipam-request-satisfied` says why no pool gave the address.

## Step 5: test the route (check `scout-answers`)

```sh
kubectl -n starfleet-085-020-01-01 exec shuttle -- curl -s -m 5 http://192.168.250.210/
```

It must print `scout v1`.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Do not change the annotation to `192.168.250.210` and stop there. The address moves, but the gateway still does not use `spec.addresses`, so `gateway-address` fails.
>
> Do not widen `starfleet-pool` to reach `.210`. The task keeps that pool as it is and wants a pool that holds only the fixed address.
>
> Do not edit the generated Service. Cilium owns it and writes it back from the Gateway.
