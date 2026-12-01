# Give A Second Team Its Own Address Pool — Solution

You solve this lab with one new pool. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get ciliumloadbalancerippools -o yaml
kubectl -n outpost-085-020-01-02 get gateway outpost-gateway
kubectl -n outpost-085-020-01-02 get service
```

`outpost-gateway` is not `Programmed` and its `LoadBalancer` Service shows `<pending>`. `kubectl describe` on that Service shows the condition `io.cilium/lb-ipam-request-satisfied` with the reason `no_pool`: the selector of `starfleet-pool` matches only the starfleet namespace.

## Step 2: create the outpost pool (check `outpost-pool`)

A pool's `serviceSelector` can match the special label `io.kubernetes.service.namespace`, which every Service has. Save this as `ciliumloadbalancerippool-outpost-pool.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: outpost-pool
spec:
  blocks:
  - start: 192.168.250.230
    stop: 192.168.250.235
  serviceSelector:
    matchLabels:
      io.kubernetes.service.namespace: outpost-085-020-01-02
```

```sh
kubectl apply -f ciliumloadbalancerippool-outpost-pool.yaml
```

## Step 3: wait for the outpost gateway (check `outpost-gateway-programmed`)

```sh
kubectl -n outpost-085-020-01-02 wait --for=condition=Programmed gateway/outpost-gateway --timeout=120s
OUTPOST_IP=$(kubectl -n outpost-085-020-01-02 get gateway outpost-gateway -o jsonpath='{.status.addresses[0].value}')
echo "$OUTPOST_IP"
```

The address must lie between `192.168.250.230` and `192.168.250.235`.

## Step 4: test both gateways (checks `outpost-answers` and `starfleet-kept`)

```sh
kubectl -n starfleet-085-020-01-02 exec shuttle -- curl -s -m 5 "http://$OUTPOST_IP/"
STARFLEET_IP=$(kubectl -n starfleet-085-020-01-02 get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet-085-020-01-02 exec shuttle -- curl -s -m 5 "http://$STARFLEET_IP/"
```

The first must print `probe outpost`, the second `scout v1`.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Do not leave out `serviceSelector`. A pool without one serves every Service in the cluster, so the next starfleet Service could take an outpost address.
>
> Do not change `starfleet-pool` to add the outpost namespace. The task keeps each team's addresses apart.
>
> Do not pin `outpost-gateway` to an address with `spec.addresses` or an annotation. The task asks only for the pool, and the gateway takes a free address from it.
