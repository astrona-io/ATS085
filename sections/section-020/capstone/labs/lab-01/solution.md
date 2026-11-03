---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Publish A Gateway On A Local Address: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-cap-01)"
```

## Step 1: Look at the Gateway

```sh
kubectl -n starfleet get gateway starfleet-gateway
kubectl -n starfleet get svc
```

Cilium created a Service of type `LoadBalancer` for the Gateway. Its address is pending and the Gateway shows no address, because no pool exists.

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
```

Apply it and read the Gateway:

```sh
kubectl apply -f pool.yaml
kubectl -n starfleet get gateway starfleet-gateway
```

The pool has no selector, so it serves the Service of the Gateway. The Gateway receives an address from the range.

## Step 3: Announce the address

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

Apply it and look for the lease:

```sh
kubectl apply -f l2-policy.yaml
kubectl -n kube-system get lease | grep cilium-l2announce
```

## Step 4: Route to the scouts

Save this as `route.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-route
  namespace: starfleet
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

Apply it:

```sh
kubectl apply -f route.yaml
```

## Step 5: Check

```sh
ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -s http://$ADDRESS/
kubectl -n starfleet exec shuttle -- curl -s http://$ADDRESS/v2
```

The first request prints `scout v1` and the second prints `scout v2`. Allow a few seconds after the last step. Submit with `astrona submit -c sections/section-020/capstone/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-020-cap-01`.

## Common pitfalls

> [!WARNING]
> Without a pool the Gateway has no address, and without a policy with `loadBalancerIPs: true` nothing announces it. A route with no `parentRefs` entry for the Gateway is not accepted. Put the more specific path rule first, or write it so that it does not depend on order, and keep the catch-all rule last.
