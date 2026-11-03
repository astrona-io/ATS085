---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Advertising Services And Pod Networks

A BGP session that carries no routes is useless. The `CiliumBGPAdvertisement` object decides what the agent sends. It supports Pod networks and several kinds of Service addresses, and each advertisement can add BGP attributes such as communities. This part writes the advertisement for the LoadBalancer addresses and for the Pod network, and shows how Cilium treats the traffic policy of a Service.

## What can be advertised

The field `advertisementType` selects the kind:

- `PodCIDR` announces the Pod network of each node (from the Kubernetes node object or from the Cilium IPAM pool).
- `CiliumPodIPPool` announces the prefixes of a Cilium Pod IP pool, when multi-pool IPAM is used.
- `Service` announces Service addresses. The `addresses` list chooses among `LoadBalancerIP`, `ClusterIP` and `ExternalIP`.
- `Interface` announces addresses of selected node interfaces.

Services need a `selector`, a label selector that picks the Services to announce. An advertisement of the type `Service` without a selector announces nothing.

## Advertise the LoadBalancer addresses

Save this as `bgpadvertisement-services.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata:
  name: services
  labels:
    advertise: bgp
spec:
  advertisements:
  - advertisementType: Service
    service:
      addresses:
      - LoadBalancerIP
    selector:
      matchExpressions:
      - key: somekey
        operator: NotIn
        values:
        - never-used-value
```

Apply it:

<!-- astrona:playground:renew -->

```sh
kubectl apply -f bgpadvertisement-services.yaml
```

The label `advertise: bgp` on the object is what the peer configuration selects. The selector `somekey NotIn never-used-value` is a known way to select every Service: a Service without the key `somekey` matches `NotIn`. Narrower selectors announce only some Services.

Now check the router:

```sh
kubectl -n bgp exec frr -- vtysh -c 'show bgp summary'
kubectl -n bgp exec frr -- vtysh -c 'show bgp ipv4 unicast'
```

The first command shows the neighbour with its state. When the state is established, the column for received prefixes shows a number. The second command lists the routes. A route for the Service address with a `/32` mask must appear, and its next hop is the address of the speaking node.

## Add the Pod network with a community

Save this as `bgpadvertisement-podcidr.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata:
  name: pod-networks
  labels:
    advertise: bgp
spec:
  advertisements:
  - advertisementType: PodCIDR
    attributes:
      communities:
        standard:
        - "65001:100"
```

Apply it:

```sh
kubectl apply -f bgpadvertisement-podcidr.yaml
```

A community is a tag on a route, written as two numbers. The router can use the tag to apply a policy, for example to accept routes with `65001:100` only on some links. Check the route and its community on the router:

```sh
kubectl -n bgp exec frr -- vtysh -c 'show bgp ipv4 unicast'
```

Find the Pod prefix of the speaking node. The command `show bgp ipv4 unicast <prefix>` shows the attributes of one route, including the community. Replace `<prefix>` with the prefix you found. An attribute list can also set `localPreference`, which ranks routes inside one AS.

## Traffic policy and what the node announces

The field `externalTrafficPolicy` of a Service changes which nodes announce its address. With `Cluster`, every selected node announces the address and forwards traffic to any backend in the cluster. With `Local`, only nodes that have a backend Pod for the Service announce the address, so traffic goes to a node that can serve it without a second hop and keeps the client source address. Set `Local` when the backend must see the client address. Make sure that the nodes with backends are among those selected by the cluster configuration.

```mermaid
flowchart TB
    A["Service bridge, policy Local"] --> N1["node with backend: announces"]
    A --> N2["node without backend: silent"]
```

The diagram shows that with the local policy only the nodes that run a backend announce the address.

## What to remember

A `CiliumBGPAdvertisement` lists the types of prefixes to announce: `PodCIDR`, `Service` with `LoadBalancerIP`, `ClusterIP` or `ExternalIP`, and others. Services need a selector, and the object needs the label that the peer configuration selects. Attributes such as communities and local preference tag the routes for the router. The traffic policy of a Service decides which nodes announce it. With these objects the router learns the routes, and the remaining task is to prove it and to find faults.

## Common pitfalls

> [!WARNING]
> A Service advertisement without a `selector` announces nothing. An advertisement without the label that the peer configuration selects is never sent. With `externalTrafficPolicy: Local`, a node without a local backend withdraws the address, so a Service with one Pod is reachable through one node only.
