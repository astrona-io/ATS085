# Host Network Mode

Sometimes there is no load balancer address to give. The network team may not hand out a range for LB IPAM, or the cluster may sit behind an external load balancer that already sends traffic to fixed node ports. For these cases Cilium can expose the gateway listener straight on the nodes. This part explains that mode, what it changes and what it costs.

## What changes

In the default mode, a gateway is reached through its own `LoadBalancer` Service address. In host network mode, the Envoy proxy listens on the network interfaces of the nodes themselves, on the port of each listener. The listener is bound to all interfaces of the node (`0.0.0.0` for IPv4, `::` for IPv6). Clients send requests to a node address and the listener port.

The two modes cannot run together. Turning host network mode on turns the load balancer mode off for every gateway in the cluster: the Service that Cilium creates for a gateway becomes a `NodePort` Service instead of a `LoadBalancer` Service. LB IPAM and the address announcements of the next modules then play no part for gateways.

```mermaid
flowchart LR
    subgraph default["Default mode"]
        C1["client"] -->|"gateway address :80"| S1["LoadBalancer Service"] --> P1["Envoy on the node"]
    end
    subgraph host["Host network mode"]
        C2["client"] -->|"node address :8080"| P2["Envoy on the node"]
    end
```

## Turning it on

Host network mode is a cluster-wide Helm setting of Cilium, not a field on the gateway:

```yaml
gatewayAPI:
  enabled: true
  hostNetwork:
    enabled: true
```

Apply it with `helm upgrade` and restart the Cilium operator and agents, as for any change to the Cilium configuration. Because it changes every gateway at once, plan it as a cluster change, not as an application change.

## Choosing ports

Each gateway's port comes from `spec.listeners[].port`. Every port becomes a port on the nodes, so it must be unique per `Gateway` across the cluster, and it must not clash with anything else that already listens on the nodes. Cilium recommends ports above `1023`.

Ports up to `1023` are privileged on Linux. The Cilium Envoy process starts without any Linux capabilities, so it cannot bind such a port unless you set the Helm value `envoy.securityContext.capabilities.keepCapNetBindService=true` and add the capability `NET_BIND_SERVICE` to the capability list of the process that runs Envoy (the separate Envoy DaemonSet or the Cilium agent, depending on how Cilium runs Envoy). A listener on port `80` in host network mode therefore needs extra configuration, and a listener on `8080` does not.

## Choosing nodes

By default every Cilium node exposes the listeners. To expose them only on some nodes, for example on dedicated edge nodes, add a node label selector under the host network settings:

```yaml
gatewayAPI:
  enabled: true
  hostNetwork:
    enabled: true
    nodes:
      matchLabels:
        role: infra
```

The node selector works only with host network mode. An empty selector selects every node.

## Limits

- Host network mode does not work with `TCPRoute` or `UDPRoute`. Use it for HTTP and TLS routes only.
- The ports are shared by the whole node, so one gateway's port is closed to every other gateway and to every other program on those nodes.
- A gateway reports at most 16 addresses in `status.addresses`, so on a large cluster not every node address is listed there.
- Clients must know the node addresses. An external load balancer or DNS record in front of the nodes usually provides one stable name.

## When to choose which mode

Choose the default mode when you can give out addresses: each gateway gets its own address, standard ports work, and Cilium can announce the address with ARP or BGP. Choose host network mode when the surrounding network already sends traffic to node addresses, or when no address range is available. Many clusters keep the default mode, because one address per gateway is easier to secure and to move.

The playground runs the default mode. Switching it to host network mode would reinstall Cilium, so the commands here are for reading. You can still look at the current setting:

```sh
kubectl -n kube-system get configmap cilium-config -o yaml | grep -i gateway
```

## Common pitfalls

> [!WARNING]
> Host network mode is cluster-wide: it turns every gateway Service into a `NodePort` Service, so LB IPAM addresses no longer apply to gateways. A listener on a port up to `1023` fails to bind unless Envoy keeps `NET_BIND_SERVICE`. Two gateways cannot share one listener port, and `TCPRoute` and `UDPRoute` do not work in this mode.
