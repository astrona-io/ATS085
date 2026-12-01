# Give A Service An Address And Announce It — Solution

You solve this lab with two cluster-wide Cilium objects. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-020-02-01 get service bridge --show-labels
kubectl get ciliumloadbalancerippools
kubectl get ciliuml2announcementpolicies
```

The external address of `bridge` is `<pending>`, its label is `pool=starfleet`, and neither Cilium object exists. Without a cloud provider, nothing hands out the address.

## Step 2: create the pool (check `pool-spec`)

A `CiliumLoadBalancerIPPool` is a list of addresses the Cilium operator may give to `LoadBalancer` Services. The `serviceSelector` limits the pool to Services with a matching label, so other Services cannot take addresses from it.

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

## Step 3: read the address of the Service (check `service-has-address`)

The operator sees a matching pool and writes an address into the status of the Service:

```sh
kubectl -n starfleet-085-020-02-01 get service bridge
```

The `EXTERNAL-IP` column now shows an address between `192.168.250.200` and `192.168.250.220`. If it stays `<pending>`, compare the pool selector with the Service label.

## Step 4: announce the address (check `policy-spec`)

An address alone is not reachable from the local network: no machine answers ARP requests for it. A `CiliumL2AnnouncementPolicy` makes one node answer for each selected Service address on the interfaces you name. `loadBalancerIPs: true` announces the addresses that LB IPAM gave out.

Save this as `l2-policy.yaml`:

```yaml
apiVersion: cilium.io/v2alpha1
kind: CiliumL2AnnouncementPolicy
metadata:
  name: starfleet-l2
spec:
  serviceSelector:
    matchLabels:
      pool: starfleet
  interfaces:
  - ^eth[0-9]+
  loadBalancerIPs: true
```

Apply it:

```sh
kubectl apply -f l2-policy.yaml
```

## Step 5: find the lease (check `lease-exists`)

The nodes elect one announcer per Service through a Kubernetes lease in `kube-system`. The lease is named `cilium-l2announce-<namespace>.<service>`, with a dot before the Service name:

```sh
kubectl -n kube-system get lease cilium-l2announce-starfleet-085-020-02-01.bridge
```

The `HOLDER` column names the node that answers for the address. The lease appears a few seconds after the policy.

## Step 6: test the address (check `service-answers`)

```sh
ADDRESS=$(kubectl -n starfleet-085-020-02-01 get service bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet-085-020-02-01 exec shuttle -- curl -s -m 5 "http://$ADDRESS/"
```

The second command prints `bridge`.

## Step 7: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Put `start` and `stop` in one list item under `blocks`. Two items, one with `start` and one with `stop`, are two broken blocks.
>
> Without `loadBalancerIPs: true` the policy announces nothing, and no lease appears.
>
> The selectors in the pool and in the policy must match the Service label `pool: starfleet` exactly. A pool without a selector also works for `bridge`, but the task asks for a pool that serves only these Services.
