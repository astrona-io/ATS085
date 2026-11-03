---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Selecting Services And Sharing Addresses

A cluster often has more than one address range: a range for public services, a range for internal ones, and a few single addresses that a firewall already allows. This part shows how a Service chooses between several pools, how several Services share one address, and how to ask for a fixed address.

## Several pools in one cluster

Each `CiliumLoadBalancerIPPool` can have a `serviceSelector`. It is a label selector, and only Services whose labels match can take an address from the pool. A pool without a selector accepts every Service that asks for a load balancer address. Give each Service exactly one matching pool, so the choice never depends on the order in which the operator reads the pools.

Look at the pool of the playground and the Services that use it.

<!-- astrona:playground:renew -->

```sh
kubectl get ciliumloadbalancerippools
kubectl -n starfleet get svc -o wide
```

Create a second pool for Services that have the label `exposure=internal`. Save this as `pool-internal.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: internal-pool
spec:
  blocks:
  - cidr: 10.200.0.0/28
  serviceSelector:
    matchLabels:
      exposure: internal
```

Apply it:

```sh
kubectl apply -f pool-internal.yaml
```

The block uses `cidr`, which is a network in the form address/prefix length. A block can also use `start` and `stop` for a range, as the first pool does. A pool can have several blocks of both kinds.

## Create a Service that picks the pool

Save this as `service-bridge-internal.yaml`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: bridge-internal
  namespace: starfleet
  labels:
    exposure: internal
spec:
  type: LoadBalancer
  selector:
    app: bridge
  ports:
  - port: 80
    targetPort: 5678
```

Apply it:

```sh
kubectl apply -f service-bridge-internal.yaml
```

Then check the address:

```sh
kubectl -n starfleet get svc bridge-internal
kubectl get ciliumloadbalancerippool internal-pool -o jsonpath='{range .status.conditions[*]}{.type}={.status}{"\n"}{end}'
```

The `EXTERNAL-IP` column must show an address from `10.200.0.0/28`. The label made the Service match `internal-pool`. The pool conditions show whether the pool is usable.

## The first and last address

A pool with a `cidr` block does not hand out the first and the last address of the network by default, because they are the network and broadcast address in a classic subnet. A pool field `allowFirstLastIPs: "Yes"` lifts the rule. Do this only for networks where those addresses are valid host addresses, such as a point-to-point link with a very small prefix.

## Request a fixed address

A Service can ask for a specific address with the annotation `lbipam.cilium.io/ips`. The value is an address or a comma-separated list. The address must be inside a pool that the Service can use. The older field `spec.loadBalancerIP` also works but Kubernetes marks it as deprecated, so use the annotation.

```yaml
metadata:
  annotations:
    lbipam.cilium.io/ips: "10.200.0.5"
```

Add this under `metadata` of a Service that also has the label `exposure: internal`. If the address is outside the pools, the Service stays without an address and the Service conditions say why.

## Share one address between Services

Two Services can use the same address if they use different ports. Give both Services the same value in the annotation `lbipam.cilium.io/sharing-key`. The Services must not use a port that the other one uses, and they must have the same `externalTrafficPolicy`. A sharing key saves addresses when a cluster offers HTTP and a metrics port from the same address.

```yaml
metadata:
  annotations:
    lbipam.cilium.io/sharing-key: "bridge-front"
```

The key is only a name that groups the Services. A second annotation, `lbipam.cilium.io/sharing-cross-namespace`, lists the namespaces that may share, and without it only Services in the same namespace share.

## Pause a pool

A pool with `spec.disabled: true` stops handing out addresses. Services that already hold an address from it keep working until they are deleted or changed. Use it to retire a range without breaking live Services.

## What to remember

A `serviceSelector` ties a pool to Services by label, and a pool without one accepts all Services. A block is a `cidr` or a `start` and `stop` range. The annotation `lbipam.cilium.io/ips` requests a fixed address, and `lbipam.cilium.io/sharing-key` lets Services with different ports share one address. A disabled pool stops new assignments without removing old ones. When an address is assigned but unreachable, the cause is outside the pool, which the next part shows how to find.

## Common pitfalls

> [!WARNING]
> Overlapping ranges in two pools are rejected or ignored, and the pool status shows a conflict. A Service that asks for an address outside every matching pool stays pending. Two Services that share an address and use the same port cannot both work.
