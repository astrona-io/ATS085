---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Give A Service An Address And Announce It

Solve this question on: `terminal`

The Service `bridge` in the namespace `starfleet` has type `LoadBalancer` and the label `pool: starfleet`. Its external address is pending, because the cluster has no address pool. The `shuttle` pod is a client.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-02-01)"
```

1. Create a `CiliumLoadBalancerIPPool` named `starfleet-pool` with one block from `192.168.250.200` to `192.168.250.220`. It must serve only Services with the label `pool: starfleet`.
2. Create a `CiliumL2AnnouncementPolicy` named `starfleet-l2` that announces the load balancer addresses of Services with the label `pool: starfleet` on interfaces whose name matches `^eth[0-9]+`.

When you finish, the Service `bridge` must have an address from the range, a lease with the prefix `cilium-l2announce-` must exist for it, and `shuttle` must receive the answer `bridge` from that address. Do not change the Service or the Deployment.
