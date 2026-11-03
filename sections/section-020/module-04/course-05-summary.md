---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Summary

An Ingress describes HTTP and HTTPS routes to Services, and a controller turns the description into traffic. Cilium serves Ingresses of the class `cilium` with the Envoy proxy in the agent, and it can serve the Gateway API with the same proxy.

## What you learned

The controller needs `ingressController.enabled` and kube-proxy replacement. For a dedicated Ingress, the operator creates a LoadBalancer Service named `cilium-ingress-<name>`, and a pool gives it an address. Rules match the host first and then the path. `Exact` matches one path, `Prefix` matches whole path elements, the longest match wins, and the default backend takes the rest. The path reaches the backend unchanged.

TLS uses a Secret of the type `kubernetes.io/tls` in the namespace of the Ingress. Annotations choose the load balancer mode, the Service type, ports, timeouts and the redirect to HTTPS.

- Ingress without a class is ignored.
- Edits to the generated Service are overwritten.
- Gateway API separates the Gateway from routes and adds filters, weights and mirroring.
- A migration runs both entry points next to each other and moves DNS last.

<!-- astrona:playground:destroy -->
