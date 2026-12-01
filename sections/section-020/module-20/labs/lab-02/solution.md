# Select Services And Share An Address — Solution

You solve this lab with one annotation on two Services and one pool. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-020-02-02 get services --show-labels
kubectl get ciliumloadbalancerippools
```

Both Services show `<pending>` as the external address, both carry `pool=starfleet`, and no pool exists.

## Step 2: set the sharing key (check `sharing-keys`)

LB IPAM gives every Service its own address unless Services ask to share one. Services with the same value in the annotation `lbipam.cilium.io/sharing-key` may get the same address, as long as their ports do not clash. Here they use ports 80 and 9090, so they can share.

Set the key before you create the pool, so the operator places both Services on one address in a single step:

```sh
kubectl -n starfleet-085-020-02-02 annotate service bridge bridge-metrics lbipam.cilium.io/sharing-key=bridge-front
```

## Step 3: create the pool (check `pool-selector`)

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
  serviceSelector:
    matchLabels:
      pool: starfleet
```

Apply it:

```sh
kubectl apply -f pool.yaml
```

## Step 4: compare the addresses (check `same-address`)

```sh
kubectl -n starfleet-085-020-02-02 get services
```

Both rows show the same `EXTERNAL-IP` from the block. The operator needs a few seconds to assign it.

## Step 5: test both ports (check `both-ports-answer`)

```sh
ADDRESS=$(kubectl -n starfleet-085-020-02-02 get service bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet-085-020-02-02 exec shuttle -- curl -s -m 5 "http://$ADDRESS:80/"
kubectl -n starfleet-085-020-02-02 exec shuttle -- curl -s -m 5 "http://$ADDRESS:9090/"
```

Both commands print `bridge`. One address now carries two Services, told apart by the port.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> The sharing key must be the same string on both Services. If it differs by one character, each Service gets its own address.
>
> Services that share an address must use different ports. Two Services on port 80 with the same key cannot share.
>
> If you create the pool first, each Service may already hold its own address when you add the key. Set the key first, or check the addresses again after you add it.
>
> A pool selector that does not match `pool: starfleet` leaves both addresses `<pending>`.
