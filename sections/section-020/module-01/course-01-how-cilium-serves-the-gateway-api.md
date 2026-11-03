---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# How Cilium Serves The Gateway API

The Gateway API is a set of Kubernetes custom resources. The resources describe intent, and an implementation turns the intent into a working proxy. This part names the objects, lists what Cilium needs to implement them, and follows one request through the pieces that Cilium creates.

## The three objects

A `GatewayClass` names an implementation. Cilium registers a class named `cilium`, and it only acts on gateways that use that class. A cluster can have several classes from several implementations at the same time.

A `Gateway` asks for a listener: a protocol, a port, and rules about which routes may attach. The platform team usually owns it, because it decides which ports and addresses are open. The field `spec.gatewayClassName` selects the implementation.

An `HTTPRoute` holds the application rules: host names, matches on path, header, method or query, and the backends that receive the request. The application team usually owns it. The field `spec.parentRefs` names the gateway that the route attaches to, and the `allowedRoutes` field of the listener decides whether the gateway accepts it.

```mermaid
flowchart LR
    C["GatewayClass: cilium"] --> G["Gateway: starfleet-gateway"]
    R["HTTPRoute: scout-route"] -->|"parentRefs"| G
    R -->|"backendRefs"| S1["Service scout-v1"]
    R -->|"backendRefs"| S2["Service scout-v2"]
```

The diagram shows the direction of the references. The route points at the gateway and at the Services. The gateway points at the class. Nothing in the Services points back, so a Service does not know that a route uses it.

## What Cilium needs

Cilium serves the Gateway API only when four conditions hold.

- The Gateway API custom resource definitions must exist before the Cilium operator starts. The operator checks for them at start-up. If you install the definitions later, restart the operator and the agents.
- Kube-proxy replacement must be on, because the redirect of traffic to the proxy uses the eBPF service handling of Cilium.
- The Helm value `gatewayAPI.enabled` must be `true`.
- The cluster must offer a way to give the gateway an address. Cilium creates a Service of type `LoadBalancer` for each gateway. In a cloud, the cloud provider gives that Service an address. In a cluster without a cloud, Cilium load balancer IP address management (LB IPAM) gives it an address from a pool that you define.

The playground meets all four. You can read the facts from the cluster.

<!-- astrona:playground:renew -->

```sh
kubectl get gatewayclass
kubectl -n kube-system get configmap cilium-config -o jsonpath='{.data.enable-gateway-api}{"\n"}{.data.kube-proxy-replacement}{"\n"}'
kubectl get ciliumloadbalancerippool
```

The class `cilium` must show `True` in the accepted column. The configuration map shows the two settings as `true`. The pool is the one that the gateway draws its address from.

## What Cilium builds

For each `Gateway` the Cilium operator creates a Service of type `LoadBalancer` that carries the listener ports. The operator also translates the gateway and its routes into a `CiliumEnvoyConfig`, which is Cilium's own resource for proxy configuration. The agent on each node passes that configuration to the Envoy proxy that Cilium runs on that node.

Look at what the gateway produced:

```sh
kubectl -n starfleet get gateway starfleet-gateway
kubectl -n starfleet get svc
kubectl -n starfleet get ciliumenvoyconfig
```

The gateway shows an address and the status `Programmed`. The Service of type `LoadBalancer` holds the same address as its external address. The `CiliumEnvoyConfig` object belongs to the gateway and is rewritten whenever the gateway or a route changes. Do not edit it by hand. The operator would overwrite the change.

## The path of one request

A request from a client takes these steps.

1. The client sends the request to the address of the gateway on port 80.
2. The eBPF program on the node that receives the packet matches the address and port against the `LoadBalancer` Service. Instead of choosing a backend pod, it redirects the connection to the local Envoy proxy. The redirect uses a transparent proxy mechanism, so the client still sees the gateway address.
3. Envoy terminates the HTTP connection, reads the request and matches it against the rules of the routes that attached to the gateway.
4. Envoy chooses a backend Service, picks one of its endpoint pods and opens a new connection to that pod.
5. The pod answers, and Envoy returns the response to the client.

```mermaid
sequenceDiagram
    participant C as client
    participant E as eBPF on the node
    participant P as Envoy proxy
    participant B as backend pod
    C->>E: "request to gateway address, port 80"
    E->>P: "redirect to local proxy"
    P->>P: "match HTTPRoute rules"
    P->>B: "new connection to chosen pod"
    B-->>C: "response through the proxy"
```

Two facts follow. The backend pod sees the connection from the proxy, not from the client, so the original client address is in a header (`X-Forwarded-For`) and not in the packet. And a rule is chosen by the proxy, not by Kubernetes: a Service that has no route rule is not reachable through the gateway.

## Try it

Send a request before any route exists. The gateway has a listener, but no rule matches.

```sh
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
echo $GATEWAY_ADDRESS
kubectl -n starfleet exec shuttle -- curl -s -i -m 5 http://$GATEWAY_ADDRESS/
```

The address comes from the pool. The response is `HTTP/1.1 404 Not Found`, which Envoy returns when no route matches. The `404` proves that the listener and the proxy work and that only the rules are missing. A timeout instead of a `404` would point at the address or the redirect, not at the routes.

## What the Gateway status tells you

The gateway reports two conditions: `Accepted` says that Cilium understood the object, and `Programmed` says that the configuration reached the proxy. Read them with:

```sh
kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{range .status.conditions[*]}{.type}={.status}{"\n"}{end}'
```

If `Programmed` is `False`, read the reason in the same status. A common reason is that the gateway has no address, because no pool matches or the pool is exhausted.

## What to remember

The Gateway API has a class, a gateway and routes. Cilium implements it with its operator and its Envoy proxy, and it needs the custom resource definitions, kube-proxy replacement, the Helm value and an address source. A request goes to the gateway address, an eBPF redirect hands it to the proxy on the node, and the proxy applies the route rules and opens a new connection to a pod. The next part writes those rules.

## Common pitfalls

> [!WARNING]
> Install the Gateway API definitions before Cilium, or restart the operator after you install them. A `Gateway` with no address stays not programmed. And remember the source address: backends see the proxy, so do not write a policy or a log filter that expects the client address in the packet.
