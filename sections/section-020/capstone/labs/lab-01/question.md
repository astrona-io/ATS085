---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Publish A Gateway On A Local Address

Solve this question on: `terminal`

The namespace `starfleet` has a Gateway `starfleet-gateway` of class `cilium`, two Deployments with Services `scout-v1` and `scout-v2` (port 80), and a client Pod `shuttle`. The Gateway has no address, because the cluster has no address pool and nothing announces addresses on the network. Cilium is installed with the Gateway API and L2 announcements on.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-cap-01)"
```

Make the Gateway reachable and route to the scouts:

1. Create a `CiliumLoadBalancerIPPool` named `starfleet-pool` with one block from `192.168.250.200` to `192.168.250.220`.
2. Create a `CiliumL2AnnouncementPolicy` named `starfleet-l2` that announces load balancer addresses on interfaces whose name matches `^eth[0-9]+`.
3. Create an `HTTPRoute` named `scout-route` in the namespace `starfleet` that attaches to `starfleet-gateway`. Requests with the path prefix `/v2` must go to `scout-v2`, and all other requests must go to `scout-v1`.

When you finish, the Gateway must have an address from the range, a lease with the prefix `cilium-l2announce-` must exist, and `shuttle` must receive `scout v1` from `/` and `scout v2` from `/v2` at the address of the Gateway. Do not change the Gateway or the Deployments.
