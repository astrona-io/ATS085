---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Ingress With Cilium And The Move To Gateway API

Many clusters already expose applications with the Kubernetes Ingress API, and the exam expects you to read and write both Ingress and Gateway API objects. An Ingress is an older, simpler object: it routes HTTP and HTTPS requests by host name and path to Services. Cilium implements Ingress with the same Envoy proxy that it uses for Gateway API.

Keep one sentence in mind: **an Ingress with the class `cilium` makes Cilium create a LoadBalancer Service, and the Envoy proxy on each node routes the requests to your Services.** You will write Ingress rules, add TLS, choose between a shared and a dedicated load balancer, and map an Ingress to Gateway API objects.

The module has four parts. The first part explains how Cilium serves an Ingress and what it creates. The second part writes rules for hosts and paths. The third part adds TLS and the annotations that change the load balancer. The fourth part maps Ingress concepts to Gateway API and shows a migration.

## Learning objectives

After this module you can:

- Enable the Cilium Ingress controller and name the objects it creates.
- Write an Ingress with host and path rules and the right `pathType`.
- Terminate TLS with an Ingress and a Secret.
- Choose a shared or dedicated load balancer with an annotation.
- Map an Ingress to a Gateway and an HTTPRoute and say what Ingress cannot express.

## Before you start

You need to know what a Service and a Secret are, and how a LoadBalancer Service gets an address from a Cilium pool. A pool gives addresses to Services that ask for them.

Your playground is a three-node kind cluster running Kubernetes 1.35 with Cilium 1.20.4. The Ingress controller is on, kube-proxy is replaced, and an address pool exists.

| Object | What it is |
| --- | --- |
| `CiliumLoadBalancerIPPool` `starfleet-pool` | Addresses 192.168.250.200 to 192.168.250.220 |
| Services `scout-v1`, `scout-v2` in `starfleet` | Two versions of the `scout` application |
| Pod `starfleet/shuttle` | A client with `curl` |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
