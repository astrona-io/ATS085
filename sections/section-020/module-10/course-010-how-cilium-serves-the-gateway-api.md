# How Cilium Serves The Gateway API

The Gateway API is a set of Kubernetes custom resources. The resources only describe what you want. An implementation reads them and builds a working proxy. This part lists what Cilium needs to do that, what it builds for each gateway, and the path that one request takes.

## The three objects, briefly

A `GatewayClass` names an implementation. Cilium registers a class named `cilium` and acts only on gateways that use it. A `Gateway` asks for listeners: a protocol and a port each. An `HTTPRoute` holds the rules that send requests to Services, and it names its gateway in `spec.parentRefs`.

```mermaid
flowchart LR
    C["GatewayClass: cilium"] --> G["Gateway: starfleet-gateway"]
    R["HTTPRoute: scout-route"] -->|"parentRefs"| G
    R -->|"backendRefs"| S["Service scout-v1"]
```

This module cares about the `Gateway`: where it listens and how clients reach it.

## What Cilium needs

Cilium serves the Gateway API only when these conditions hold:

- The Gateway API custom resource definitions exist before the Cilium operator starts. The operator checks for them at start-up. If you install them later, restart the operator.
- Kube-proxy replacement is on (`kubeProxyReplacement=true`), because Cilium's eBPF service handling sends gateway traffic to the proxy.
- The layer 7 proxy is on (`l7Proxy=true`). It is on by default.
- The Helm value `gatewayAPI.enabled` is `true`.
- Something gives the gateway an address. By default Cilium creates a Service of type `LoadBalancer` for each gateway. In a cloud, the cloud provider gives that Service an address. Without a cloud, Cilium load balancer IP address management (LB IPAM) gives it an address from a pool that you define.

You can read most of these facts from the playground:

```sh
kubectl get gatewayclass
kubectl -n kube-system get configmap cilium-config -o jsonpath='{.data.enable-gateway-api}{"\n"}{.data.kube-proxy-replacement}{"\n"}'
kubectl get ciliumloadbalancerippool
```

The class `cilium` shows `True` in the accepted column, and the configuration map shows both settings as `true`.

## What Cilium builds for each gateway

For each `Gateway` the Cilium operator does two things:

- It creates a Service of type `LoadBalancer` in the gateway's namespace. The Service carries the listener ports. Its external address is the gateway's address.
- It translates the gateway and its routes into a `CiliumEnvoyConfig`, Cilium's own resource for proxy configuration. The Cilium agent on each node hands that configuration to the Envoy proxy that runs on the node.

Look at both in the playground:

```sh
kubectl -n starfleet get gateway starfleet-gateway
kubectl -n starfleet get service
kubectl -n starfleet get ciliumenvoyconfig
```

The `LoadBalancer` Service and the gateway show the same address. Both generated objects belong to the gateway. Do not edit them by hand: the operator rewrites them every time the gateway or a route changes. If you want a different address, change the `Gateway`, as the next part shows.

## The path of one request

1. The client sends a request to the gateway address on port 80.
2. The eBPF program on the node that receives the packet matches the address and port against the `LoadBalancer` Service. Instead of picking a backend pod, it hands the connection to the local Envoy proxy. The kernel's transparent proxy feature (`TPROXY`) does the hand-over, so the client still talks to the gateway address.
3. Envoy reads the HTTP request and matches it against the rules of the attached routes.
4. Envoy picks a backend pod of the chosen Service and opens a new connection to it.
5. The pod answers through Envoy.

```mermaid
sequenceDiagram
    participant C as client
    participant E as eBPF on the node
    participant P as Envoy proxy
    participant B as backend pod
    C->>E: "request to the gateway address, port 80"
    E->>P: "hand over to the local proxy"
    P->>P: "match the route rules"
    P->>B: "new connection to a chosen pod"
    B-->>C: "response through the proxy"
```

Two facts follow. The backend pod sees the proxy as the source, so the client address is in the `X-Forwarded-For` header, not in the packet. And if no route rule matches, Envoy answers `404 Not Found`. A `404` therefore proves that the address and the proxy work and that only the rules are missing. A timeout points at the address or the hand-over instead.

## Try it

Read the address and send a request from the client pod:

```sh
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
echo "$GATEWAY_ADDRESS"
kubectl -n starfleet exec shuttle -- curl -s -m 5 "http://$GATEWAY_ADDRESS/"
```

The address is one of the pool addresses, and the answer is `scout v1`, because `scout-route` sends every request to `scout-v1`.

## What the gateway status tells you

A gateway reports the condition `Accepted` (Cilium understood the object) and the condition `Programmed` (the configuration reached the proxy and the gateway has an address). Read them with:

```sh
kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

When `Programmed` is `False`, the reason and the message in the same condition tell you why. The most common cause is a gateway without an address: no pool serves its Service, or the pool has no free address.

## Common pitfalls

> [!WARNING]
> Install the Gateway API definitions before Cilium, or restart the operator after you install them. Do not edit the generated Service or `CiliumEnvoyConfig`; change the `Gateway` instead. And remember that backends see the proxy as the source address.
