---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# BGP And Service Addresses

A Service address from a pool is only useful when the network sends packets for it to a node of the cluster. Layer 2 announcements do this with ARP on one flat network. This part explains the other way: the nodes tell the routers which addresses they own by using BGP, so the routers can forward packets across several networks.

## The problem that BGP solves

A router keeps a routing table: for each destination prefix, it stores the next hop, which is the address of the neighbour that gets the packet next. A static route is a table entry that an administrator writes by hand. When a cluster has dozens of nodes and Service addresses that change, static routes do not scale. A routing protocol lets the neighbours exchange these entries automatically.

BGP is the routing protocol of the internet and of many data center networks. Two routers that run BGP form a session over a TCP connection on port 179. Each side sends the prefixes it can reach, and each side removes a prefix when it withdraws it or when the session breaks.

## Terms you need

- An autonomous system (AS) is a group of routers under one administration. Each AS has a number, the autonomous system number (ASN). Private ASNs use the range 64512 to 65534.
- A peer is the router on the other side of a session. A session between two different ASNs is external BGP (eBGP). A session inside one ASN is internal BGP (iBGP).
- An advertisement is a message that says "I can reach this prefix". A withdrawal is a message that removes the prefix.
- The AS path is the list of ASNs that an advertisement passed. A router uses it to avoid loops and to prefer short paths.

In this module, the cluster nodes use ASN 65001, and the router uses ASN 65000. They form an eBGP session.

## What the nodes announce

A node can announce three kinds of prefixes. It can announce the address of a LoadBalancer Service as a single host route (a `/32` for IPv4). It can announce the Pod network of the node, so the router can send traffic to Pods directly. It can also announce ClusterIP and external IP addresses of Services. After a router learns a `/32` for the Service address, it forwards packets for that address to the node that announced it.

```mermaid
flowchart LR
    C["client"] --> R["router, ASN 65000"]
    R -->|"route 192.168.250.200/32"| N["node, ASN 65001"]
    N --> P["Pod"]
```

The diagram shows that the router learns the Service address from the node and sends packets to that node.

## BGP or layer 2

Both ways make a pool address reachable. They differ in these points:

| Property | Layer 2 announcements | BGP |
| --- | --- | --- |
| Network | Clients on the same layer 2 network | Routed network with BGP routers |
| Load spreading | One node answers for an address | A router can use several nodes (equal-cost multi-path, ECMP) |
| Failover | Lease timeout, then a new leader | BGP timers and withdrawal |
| Needs | A flat network | A BGP-capable router and agreed ASNs |

Choose layer 2 for a small local network such as a lab. Choose BGP when routers already run BGP, when you need to spread traffic over several nodes, or when clients are on other networks.

## Look at the starting state

The playground has a pool, a Service, and the router, but no BGP configuration yet.

<!-- astrona:playground:renew -->

```sh
kubectl get nodes -l bgp=enabled
kubectl -n starfleet get svc bridge
kubectl -n bgp get pod frr -o wide
kubectl api-resources --api-group=cilium.io | grep -i bgp
```

The first command shows the node that will speak BGP. The Service `bridge` has an address from the pool. The router Pod runs on the host network of the second worker, so its address is the address of that node. The last command lists the Cilium BGP resource kinds that you will use in the next parts.

Ask the router for its sessions. The router lists the node `...-worker` as a neighbour, but the session cannot start yet:

```sh
kubectl -n bgp exec frr -- vtysh -c 'show bgp summary'
```

`vtysh` is the shell of FRR. The neighbour is in the state `Active`, which means the router tries to connect and gets no answer, because the Cilium agent does not speak BGP yet.

## What to remember

BGP lets routers exchange the prefixes they can reach over TCP sessions between peers with an ASN each. A cluster node that speaks BGP can announce Service addresses and Pod networks, and the router installs routes to the node. Layer 2 announcements suit one flat network, and BGP suits routed networks and traffic spread over several nodes. The open question is how to switch BGP on in Cilium and describe the session, which the next part shows.

## Common pitfalls

> [!WARNING]
> Both sides of an eBGP session must name the ASN of the other correctly, or the session never reaches the established state. A router that has no route to the node cannot open the TCP connection. Do not use a public ASN in a lab.
