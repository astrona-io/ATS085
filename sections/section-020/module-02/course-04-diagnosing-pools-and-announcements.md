---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Diagnosing Pools And Announcements

A Service with an address in the `EXTERNAL-IP` column can still be unreachable. Two separate systems must work: the pool assigns the address, and the layer 2 announcement makes the network send packets for that address to a node. This part gives a routine that finds out which of the two failed, and which object to read at each step.

## Step one: does the Service have an address

Start with the Service. A column `EXTERNAL-IP` with the value `<pending>` means that the pool did not assign an address.

<!-- astrona:playground:renew -->

```sh
kubectl -n starfleet get svc -o wide
kubectl get ciliumloadbalancerippools
```

The second command lists each pool with its counters, such as the number of addresses in use and the number available. When the available count is zero, the pool is full. When a Service stays pending with free addresses, the Service labels probably do not match the `serviceSelector` of any pool.

Read the conditions of the pool and of the Service for the reason.

```sh
kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
kubectl -n starfleet describe svc bridge
```

A pool condition such as `io.cilium/conflicting-pool` means that two pools overlap. In the `describe` output, read the events at the end of the page. They name the component that failed to assign an address.

## Step two: is the address announced

The announcement is a separate feature. A `CiliumL2AnnouncementPolicy` selects Services and nodes. For each selected Service address, one node becomes the leader and answers Address Resolution Protocol (ARP) requests for it. ARP is the protocol that asks "who has this IP address" on a local network and gets a media access control (MAC) address as the answer.

Each Service has a lease, a small Kubernetes object that a node renews to show it is the leader. List the leases:

```sh
kubectl -n kube-system get leases | grep l2announce
```

There is one lease for each announced Service, and the holder column names the node that is the leader. If a Service has no lease, check the policy: its `serviceSelector` must match the Service labels, and its `interfaces` and `nodeSelector` must select at least one node with a matching network interface.

```sh
kubectl get ciliuml2announcementpolicy -o yaml
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep -i L2Announcements
```

The setting `EnableL2Announcements` must be `true` in the agent.

## Step three: does the network reach the leader

A lease only shows the decision. The test is whether another host on the same layer 2 network sees the leader. In the playground, a kind node is a container on one Docker network, so the other node is on the same layer 2 network. Ask for the address from the other node:

```sh
kubectl -n kube-system get lease -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.spec.holderIdentity}{"\n"}{end}' | grep l2announce
docker exec $(kubectl get nodes -o name | head -1 | sed 's|node/||') ip neigh
```

The first command prints the holders. The second prints the neighbour table of the first node. Run it after a request to the Service address, so the table has an entry for it. Its hardware address must belong to the node that holds the lease. The second command assumes that the nodes are Docker containers, as in kind.

```mermaid
flowchart TB
    A["Service pending?"] -->|"yes"| B["check pool and labels"]
    A -->|"no"| C["lease exists?"]
    C -->|"no"| D["check policy and setting"]
    C -->|"yes"| E["ARP answer from leader?"]
    E -->|"no"| F["check interface and network"]
```

The diagram shows the order of the checks: the pool first, then the lease, then the network.

## Leader change

When the leader node stops, another node takes over the lease after the lease duration passes. The new leader sends a gratuitous ARP, a reply that nobody asked for, so the network updates its table. The time to recover depends on the lease settings of the agent, so a failover takes seconds and not milliseconds. A long-lived connection can break during the change.

Two other limits matter. All traffic for one address goes through one node, so layer 2 announcement does not spread load over several nodes. And the announced address must be on the same layer 2 network as the nodes, so it cannot cross a router.

## What to remember

Diagnose in this order: the Service address, the pool status, the lease of the announcement, and the answer on the network. A pending Service points to the pool and its selector. A missing lease points to the policy, the setting `l2announcements.enabled` or the interface selection. A lease without reachability points to the network. This closes the module: pools assign addresses, and announcements make the network use them.

## Common pitfalls

> [!WARNING]
> An `interfaces` list that does not match the node interface names, such as `eth0` against `ens3`, gives no lease. Raising the number of Services without raising the Kubernetes client rate limit of the agent can slow lease renewal. Do not test reachability only from the node that is the leader, because that node answers for itself.
