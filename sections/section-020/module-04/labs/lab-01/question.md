---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Route Requests With An Ingress

Solve this question on: `terminal`

The `starfleet` namespace has two versions of an application: the Service `scout-v1` answers `scout v1` and the Service `scout-v2` answers `scout v2`, both on port 80. The IngressClass `cilium` exists and an address pool is ready. No Ingress exists. The `shuttle` pod is a client.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-04-01)"
```

Create one Ingress named `scout` in `starfleet` with the class `cilium`. It has these rules:

1. For the host `scout.starfleet.test`, the path prefix `/v2` goes to `scout-v2`.
2. For the host `scout.starfleet.test`, the path prefix `/v1` goes to `scout-v1`.
3. Every other request goes to `scout-v1` through the default backend.

When you finish, the Ingress must have an address, and requests from `shuttle` to that address must be answered as the rules say. Do not change the Services or the Deployments.
