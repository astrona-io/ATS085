---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Route Requests With An HTTPRoute

Solve this question on: `terminal`

The `starfleet` namespace has two versions of an application: the Service `scout-v1` answers `scout v1` and the Service `scout-v2` answers `scout v2`, both on port 80. The Gateway `starfleet-gateway` of the class `cilium` has a listener on port 80 and no route. The `shuttle` pod is a client.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-01-01)"
```

Create one `HTTPRoute` named `scout-route` in `starfleet`. It attaches to `starfleet-gateway` and has these rules:

1. Requests with the path prefix `/` go to `scout-v1`.
2. Requests with the path prefix `/canary` go to `scout-v2`.
3. Requests with the header `x-team: bridge` go to `scout-v2`, whatever their path.

When you finish, the route must report `Accepted` and `ResolvedRefs` as `True`, and requests from `shuttle` to the address of the gateway must be answered as the rules say. Do not change the gateway, the Services or the Deployments.
