---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Give A Service An Address And Announce It: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-02-01)"
```

## Step 1: Look at the Service

```sh
kubectl -n starfleet get svc bridge --show-labels
```

The address is pending and the label is `pool=starfleet`.

## Step 2: Create the pool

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

Apply it and read the Service:

```sh
kubectl apply -f pool.yaml
kubectl -n starfleet get svc bridge
```

## Step 3: Create the announcement policy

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

## Step 4: Check

```sh
kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}{"\n"}'
kubectl -n kube-system get lease | grep cilium-l2announce
ADDRESS=$(kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet exec shuttle -- curl -s http://$ADDRESS/
```

The address must lie between 192.168.250.200 and 192.168.250.220, the lease must exist and the answer must be `bridge`. Leases appear a few seconds after the policy, so repeat the second command if it prints nothing. Submit with `astrona submit -c sections/section-020/module-02/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-020-02-01`.

## Common pitfalls

> [!WARNING]
> Put `start` and `stop` in one list item. A policy needs `loadBalancerIPs: true`, or nothing is announced. The selector in the pool and in the policy must match the label of the Service exactly.
