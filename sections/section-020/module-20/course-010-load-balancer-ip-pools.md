# Load Balancer IP Pools

Cilium LB IPAM is always on. It watches Services of type `LoadBalancer` and gives each one an address from a pool that matches it. This part shows the pool object, the ways a Service selects or requests an address, and how to read the result.

## Why a Service waits

A Service of type `LoadBalancer` is a request, not an action. Kubernetes records the request and waits for a controller to write an address into the status of the Service. Without a controller, the column `EXTERNAL-IP` shows `<pending>`. Look at the Service in the playground:

```sh
kubectl -n starfleet get svc bridge
kubectl get ciliumloadbalancerippool
```

The Service is pending and no pool exists. LB IPAM has a controller, but it has no addresses to hand out.

## The pool

A `CiliumLoadBalancerIPPool` lists blocks of addresses. A block is either a CIDR or a `start` and `stop` pair. The pool is cluster-scoped, so it has no namespace.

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

Put `start` and `stop` in the same list item. Two separate items are two blocks, and each is invalid. The field `serviceSelector` is a label selector for Services. A pool without a selector serves every Service, and a pool with a selector serves only the Services whose labels match. The field `disabled` set to `true` stops new allocations while it keeps the addresses that are already in use.

## Read the result

LB IPAM writes the address and a condition into the status of the Service. Read both:

```sh
kubectl -n starfleet get svc bridge
kubectl -n starfleet get svc bridge -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

The Service now has an address from the range. The condition type is `io.cilium/lb-ipam-request-satisfied`. The status `True` with the reason `satisfied` means that the allocation worked. The reason `no_pool` means that no enabled pool matches the Service. Read this condition first whenever an address is missing.

The pool also reports its own state. A pool shows how many addresses are available, and it shows a `Conflicting` condition when its blocks overlap with another pool. Check it after every change:

```sh
kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{range .status.conditions[*]}{.type}={.status}{"\n"}{end}'
```

Pools must not overlap. When two pools overlap, Cilium marks the later pool as conflicting and does not use it. A conflicting pool gives no addresses, and a Service that depends on it stays pending.

## Choose or request an address

Three mechanisms control which address a Service receives.

- A selector on the pool limits which Services may use the pool. Use it to keep one team's Services in one range.
- The annotation `lbipam.cilium.io/ips` on the Service requests specific addresses as a comma-separated list. The addresses must lie in a pool that matches the Service, and they must be free.
- A pool can be selected by the namespace or the name of the Service, because the selector can use the built-in labels `io.kubernetes.service.namespace` and `io.kubernetes.service.name`.

A request through the annotation looks like this:

```yaml
metadata:
  annotations:
    lbipam.cilium.io/ips: "192.168.250.210"
```

If the requested address is taken or outside every matching pool, the condition shows that the request was not satisfied. Cilium does not fall back to another address for a named request.

## Which Services LB IPAM serves

A cluster can run more than one load balancer implementation, for example a cloud provider's controller next to Cilium. The Service field `spec.loadBalancerClass` says which implementation must handle the Service. You can set it only when you create the Service; Kubernetes does not let you change it later.

LB IPAM gives addresses to Services without a class, and to Services with one of the two Cilium classes:

- `io.cilium/l2-announcer`: the address is announced with L2 announcements, the topic of the next part.
- `io.cilium/bgp-control-plane`: the address is announced by the Cilium BGP control plane, the topic of the next module.

```yaml
spec:
  type: LoadBalancer
  loadBalancerClass: io.cilium/l2-announcer
```

LB IPAM ignores a Service with any other class completely. It does not even write a condition into the Service status, so the Service simply stays without an external address. If you want LB IPAM to serve only Services that name a Cilium class, install Cilium with the Helm value `defaultLBServiceIPAM=none`.

A Service of type `LoadBalancer` also gets a node port by default, like a `NodePort` Service. With Cilium, clients send traffic to the load balancer address itself and Cilium on the node forwards it, so clients never use the node port. Set `spec.allocateLoadBalancerNodePorts: false` to create the Service without node ports.

## Which range to choose

LB IPAM does not check that an address is reachable. It only hands out addresses from your pool. The range must be an address range that your network can deliver to the cluster nodes. In a cloud or a data centre, choose addresses that the network team reserved for this use. When the range lies in the same network as the nodes, L2 announcements can deliver it, as the next part shows. When it lies in another network, a routing protocol such as BGP must advertise it.

The playground range 192.168.250.200 to 192.168.250.220 is only a label for the exercises. The commands inside the cluster work with it, because a pod reaches a load balancer address through the eBPF service handling and not through a real network.

## Try it

Send a request from the client pod to the address of the Service:

```sh
ADDRESS=$(kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet exec shuttle -- curl -s -m 5 http://$ADDRESS/
```

The answer is `bridge`. The pod reached the address because Cilium translates the load balancer address to a backend pod in the eBPF datapath on the node of the client. No network device had to own the address for this to work. From a machine outside the cluster, however, a packet to that address needs a device that answers for it. The next part explains how that happens.

## What to remember

A `LoadBalancer` Service waits for a controller. Cilium LB IPAM is that controller, and it gives out addresses from `CiliumLoadBalancerIPPool` objects. A pool holds blocks and an optional service selector, and pools must not overlap. The Service condition `io.cilium/lb-ipam-request-satisfied` says whether the request worked, and the reason `no_pool` says that no pool matches. The annotation `lbipam.cilium.io/ips` asks for specific addresses.

## Common pitfalls

> [!WARNING]
> A selector that does not match the labels of the Service leaves it pending with the reason `no_pool`. A pool with overlapping blocks is conflicting and unused. A range that your network cannot deliver gives an address that works inside the cluster and fails from outside.
