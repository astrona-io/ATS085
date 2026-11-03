---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Summary

The Gateway API describes inbound traffic with a class, a gateway and routes. Cilium implements it with its operator, which creates a `LoadBalancer` Service and a `CiliumEnvoyConfig` for each gateway, and with the Envoy proxy that runs on every node.

## What you learned

Cilium serves the Gateway API when the custom resource definitions exist before the operator starts, kube-proxy replacement is on, `gatewayAPI.enabled` is `true` and the gateway can receive an address. A request goes to the gateway address. The eBPF program on the node redirects it to the local proxy. The proxy matches the route rules and opens a new connection to a backend pod, so the backend sees the proxy as the source.

An `HTTPRoute` holds rules with matches and weighted backends. More specific rules win over less specific rules, whatever their order in the file. Weights are relative shares, and a split is statistical. The route conditions `Accepted` and `ResolvedRefs` tell whether the gateway took the route and whether the backends exist. A `404` points at the rules, a `503` at missing backend pods and a timeout at the address or the proxy.

An HTTPS listener with `tls.mode: Terminate` and a `certificateRefs` Secret ends TLS at the gateway. The Secret holds `tls.crt` and `tls.key`, and the host name of the listener must match the certificate. Routes pick a listener with `sectionName`, and a `ReferenceGrant` allows a reference across namespaces. After a rule matches, filters change the request: they set headers, rewrite the path or host, answer with a redirect, or copy the request to a second backend.

- The `Gateway` owns the listener, the `HTTPRoute` owns the rules.
- Install the Gateway API definitions before Cilium.
- The longer path or the rule with more header matches wins.
- Read the gateway `Programmed` condition and the route conditions first.
- The listener status shows whether the certificate Secret resolved.
- Filters run in list order, and a `RequestRedirect` needs no backend.

<!-- astrona:playground:destroy -->
