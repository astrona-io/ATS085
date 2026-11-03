---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Verifying Sessions And Routes

A BGP setup can fail in three places: the TCP connection, the BGP session, and the route exchange. Each place has its own symptom and its own command. This part reads the state from both sides, then breaks the setup in a controlled way to see the symptoms.

## The session states

A BGP session moves through states. `Idle` means the side is not trying yet. `Connect` and `Active` mean that it tries to open the TCP connection. `OpenSent` and `OpenConfirm` mean that the TCP connection exists and the sides exchange their parameters. `Established` means that the session works and routes can flow. A session that stays in `Connect` or `Active` has a network problem. A session that moves back and forth between states has a parameter mismatch, such as a wrong ASN.

## Read the Cilium side

The Cilium command line tool prints the peers of every node:

<!-- astrona:playground:renew -->

```sh
cilium bgp peers
cilium bgp routes advertised ipv4 unicast
cilium bgp routes available ipv4 unicast
```

The first command lists each peer with its ASN, session state, uptime and the number of routes advertised and received. The second lists the routes that the agent sends to the peers. The third lists the routes that the agent could send, including the ones that no peer receives. A route in the available list but not in the advertised list is filtered by the advertisement selection or the peer configuration.

The Kubernetes objects hold the same state:

```sh
kubectl get ciliumbgpnodeconfig -o yaml
```

Look for the `status` of each instance and peer. It carries the session state that the agent reports.

## Read the router side

The router tells the other half of the story. Run these two commands on the router:

```sh
kubectl -n bgp exec frr -- vtysh -c 'show bgp summary'
kubectl -n bgp exec frr -- vtysh -c 'show ip route bgp'
```

The first shows the neighbour state and the received prefix count. The second shows the routes that the router installed in its forwarding table. A route can be in the BGP table but missing from the forwarding table if a better route exists, for example a connected route for the same prefix.

## Break the setup on purpose

Change the ASN of the peer in the cluster configuration to a wrong value and watch the effect. Use `kubectl patch` with a JSON patch:

```sh
kubectl patch ciliumbgpclusterconfig starfleet-bgp --type json -p '[{"op":"replace","path":"/spec/bgpInstances/0/peers/0/peerASN","value":65099}]'
sleep 20
cilium bgp peers
kubectl -n bgp logs pod/frr --tail=20
```

The session leaves the established state, because the agent now expects the router to use ASN 65099, while the router answers with ASN 65000, so the agent refuses the session. The log of the router names the reason in a notification message. Restore the value:

```sh
kubectl patch ciliumbgpclusterconfig starfleet-bgp --type json -p '[{"op":"replace","path":"/spec/bgpInstances/0/peers/0/peerASN","value":65000}]'
```

The session returns to the established state after the timers run.

## A routine for faults

Check in this order:

1. Is a node configuration present for the node? If not, check the `nodeSelector` and the node labels.
2. Is the session established? If not, check the peer address, the ASN on both sides, firewalls on TCP port 179, and the router log.
3. Does the router receive prefixes? If not, check that the peer configuration selects an advertisement by label, and that the advertisement selector matches the Service.
4. Does the router install them? If not, check the routing policy of the router. FRR rejects eBGP routes without a policy unless the router configuration disables that rule.
5. Does traffic arrive? Test from a host behind the router. Check the traffic policy of the Service.

```mermaid
flowchart TB
    A["node config exists"] --> B["session established"]
    B --> C["router receives prefixes"]
    C --> D["router installs routes"]
    D --> E["traffic arrives"]
```

The diagram shows the checks in the order in which a fault blocks the next step.

## Restarts

With graceful restart on, the router keeps the learned routes for the restart time while the agent restarts, and traffic continues. Without it, the router removes the routes when the session drops, and clients lose the Service until the session returns. Test it by restarting the agent with `kubectl -n kube-system rollout restart ds/cilium` and watching `show ip route bgp` on the router.

## What to remember

Read the Cilium side with `cilium bgp peers` and the route lists, and read the router with `show bgp summary` and `show ip route bgp`. A session that stays in `Connect` or `Active` has a network or address fault, and a session that never reaches `Established` often has an ASN fault. An established session without prefixes has an advertisement fault, and prefixes that are not installed have a router policy fault. Graceful restart protects traffic during agent restarts. These checks complete the path from a Service address to a route in the network.

## Common pitfalls

> [!WARNING]
> Changing the ASN or the address on only one side drops the session. A restart test with timers that are too short can flap the session. Reading only the Cilium side hides faults that exist only on the router.
