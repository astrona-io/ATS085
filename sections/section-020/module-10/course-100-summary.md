# Summary

A Cilium gateway is reached through a Service that Cilium creates for it. Where that Service gets its address decides where clients send their requests.

## What you learned

Cilium serves the Gateway API when the custom resource definitions exist before the operator starts, kube-proxy replacement and the layer 7 proxy are on, `gatewayAPI.enabled` is `true`, and the gateway can receive an address. For each gateway the operator creates a `LoadBalancer` Service and a `CiliumEnvoyConfig`. A request goes to the gateway address, the eBPF program on the node hands it to the local Envoy proxy, and the proxy applies the route rules and opens a new connection to a backend pod.

Without a cloud provider, LB IPAM gives the generated Service an address from a `CiliumLoadBalancerIPPool` that serves it. A pool holds blocks written as a range or a prefix, and its `serviceSelector` can match labels, the namespace (`io.kubernetes.service.namespace`) or the name (`io.kubernetes.service.name`) of a Service. A pool per namespace keeps the addresses of two teams apart.

`spec.addresses` with the type `IPAddress` asks for a fixed address. The address must be in an enabled pool that serves the gateway's Service. The older annotation `io.cilium/lb-ipam-ips` in `spec.infrastructure.annotations` wins over `spec.addresses` and is planned for deprecation, so remove it when you move to `spec.addresses`. `status.addresses`, the `Programmed` condition and the external address of the generated Service show which address the gateway really has, and the Service condition `io.cilium/lb-ipam-request-satisfied` explains a missing one.

An `HTTPRoute` attaches to a gateway through `spec.parentRefs`, and the listener's `allowedRoutes` decides which namespaces may attach. The Cilium operator writes `Accepted` and `ResolvedRefs` under `status.parents` of the route and copies every accepted route into the gateway's `CiliumEnvoyConfig`. Envoy then picks the most specific match, and a rule without `matches` catches every other path.

Host network mode puts the gateway listeners on the node interfaces instead. It is a cluster-wide Helm setting, it turns gateway Services into `NodePort` Services, it can be limited to some nodes, it works best with ports above `1023`, and it does not support `TCPRoute` or `UDPRoute`.

- Change the `Gateway`, never the Service or `CiliumEnvoyConfig` that Cilium generates.
- A fixed address needs a pool that holds it and serves the gateway's Service.
- Remove `io.cilium/lb-ipam-ips` when you set `spec.addresses`.
- Read `status.addresses` and `Programmed` first, then the Service conditions.
- Read the route's `Accepted` and `ResolvedRefs` before you test with `curl`.
- A `404` from the gateway means the address works and a rule is missing; a timeout points at the address.
- Host network mode is a cluster change, not an application change.

<!-- astrona:playground:destroy -->
