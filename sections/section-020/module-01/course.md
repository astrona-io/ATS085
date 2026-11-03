---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Gateway API Routing With Cilium

A cluster must accept traffic from outside and decide which workload receives each request. The Kubernetes Gateway API describes that decision with three objects: a class of implementation, a gateway that listens, and routes that map requests to Services. Cilium is one implementation of this API. This module explains what Cilium builds from those objects, and how you write an `HTTPRoute` that sends requests to different backends by path, header and weight.

Keep one sentence in mind: **the Gateway declares a listener, the HTTPRoute declares the rules, and Cilium turns both into configuration for its Envoy proxy on each node.** You will create a route, read the status that Cilium writes back, and send requests that match different rules.

The module has four parts. The first part follows a request from the client to the backend and shows which Cilium component does each step. The second part writes the `HTTPRoute` rules that match on path and header, splits traffic by weight, and shows how to read the route status when a rule does not work. The third part adds an HTTPS listener with a certificate Secret. The fourth part changes requests with header, redirect, rewrite and mirror filters.

## Learning objectives

After this module you can:

- Name the three Gateway API objects and say who owns each: the platform team or the application team.
- State what Cilium needs before it serves the Gateway API.
- Describe the path of a request through the eBPF datapath, the Envoy proxy and the backend pod.
- Write an `HTTPRoute` that matches on path prefix, on a header and on weight.
- Read the `Accepted` and `ResolvedRefs` conditions of a route and the address of a gateway.
- Add an HTTPS listener with `tls.mode: Terminate` and a certificate Secret, and attach a route to it with `sectionName`.
- Use the filters `RequestHeaderModifier`, `URLRewrite`, `RequestRedirect` and `RequestMirror`.

## Before you start

You need to know what a Service is and what a Deployment is. A Service gives a set of pods one stable address, and a Deployment keeps a set of identical pods running.

Your playground is a two-node kind cluster running Kubernetes 1.35. Cilium 1.20.4 is the network plugin, it replaces kube-proxy, and its Gateway API support is on. A pool of addresses is configured so that the gateway receives an address. The example workloads are two versions of one application.

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployments and Services `scout-v1`, `scout-v2` | Two versions of one application; each answers with its own name |
| `starfleet` | Gateway `starfleet-gateway` | A listener on port 80 of the class `cilium`; no route is attached yet |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |
| cluster | CiliumLoadBalancerIPPool `starfleet-pool` | The addresses that gateways and load balancer Services can receive |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
