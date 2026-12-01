# Exposing A Gateway With Cilium

A gateway is only useful when clients outside the cluster can reach it. That means it needs an address that the network knows, and a place where traffic for that address enters the cluster. This module is about that part: how Cilium gives a Gateway an address, how you choose that address, and how you can put the gateway listener straight on the nodes instead.

Keep one sentence in mind: **a Cilium Gateway is reached through a Service that Cilium creates for it, and the address of that Service decides where clients send their requests.**

The rules inside a gateway, such as `HTTPRoute` matches, weights and filters, are taught in the course on Service networking (ATS084). Certificates for HTTPS listeners are taught in the course on network security (ATS086). This module shows how a route attaches to a Cilium gateway and how you read its status, and uses one path match without explaining the others.

## Learning objectives

After this module you can:

- State what Cilium needs before it serves the Gateway API, and what it creates for each `Gateway`.
- Follow one request from the gateway address through the eBPF datapath and the Envoy proxy to a backend pod.
- Give a `Gateway` a fixed address with `spec.addresses` and a `CiliumLoadBalancerIPPool`.
- Read `status.addresses`, the `Programmed` condition and the generated `LoadBalancer` Service to see which address a gateway really has.
- Explain why the `io.cilium/lb-ipam-ips` annotation wins over `spec.addresses`, and why you should move away from it.
- Keep the addresses of two teams apart with a pool that serves only one namespace.
- Describe host network mode, when to use it and what it changes.
- Attach an `HTTPRoute` to a Cilium gateway and read its `Accepted` and `ResolvedRefs` conditions.

## Before you start

You need to know what a Service is and what the types `ClusterIP`, `NodePort` and `LoadBalancer` mean. You also need to recognise a `Gateway` and an `HTTPRoute`.

Your playground is a two-node kind cluster running Kubernetes 1.37. Cilium 1.21.0-pre.4 is the network plugin, it replaces kube-proxy, and its Gateway API support is on.

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployments and Services `scout-v1`, `scout-v2` | Two versions of one application; each answers with its own name |
| `starfleet` | Gateway `starfleet-gateway` | A listener on port 80 of the class `cilium` |
| `starfleet` | HTTPRoute `scout-route` | Sends every request to `scout-v1` |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |
| cluster | CiliumLoadBalancerIPPool `starfleet-pool` | The addresses `192.168.250.200` to `192.168.250.220` |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
