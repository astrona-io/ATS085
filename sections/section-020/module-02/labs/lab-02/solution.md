---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Select Services And Share An Address: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-02-02)"
```

## Step 1: Read the start state

```sh
kubectl -n starfleet get svc
kubectl get ciliumloadbalancerippools
```

Both Services show `<pending>` as the external address, and no pool exists.

## Step 2: Create the pool

Save this as `pool-starfleet.yaml`:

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
kubectl apply -f pool-starfleet.yaml
```

## Step 3: Set the sharing key

```sh
kubectl -n starfleet annotate svc bridge bridge-metrics lbipam.cilium.io/sharing-key=bridge-front
```

## Step 4: Check

```sh
kubectl -n starfleet get svc
```

Both Services show the same external address. The operator needs some seconds to assign it.

Submit with `astrona submit -c sections/section-020/module-02/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-020-02-02`.

## Common pitfalls

> [!WARNING]
> Services that share an address must use different ports. If the sharing key differs by a character, each Service gets its own address. A pool selector that does not match the Service labels leaves the address pending.
