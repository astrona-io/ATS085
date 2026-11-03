---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Select Services And Share An Address

Solve this question on: `terminal`

The Services `bridge` (port 80) and `bridge-metrics` (port 9090) in `starfleet` are of type `LoadBalancer` and have the label `pool: starfleet`. They have no address, because the cluster has no address pool. The team has few addresses and wants both Services to use one.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-02-02)"
```

Change the cluster so that:

1. A `CiliumLoadBalancerIPPool` named `starfleet-pool` has one block from `192.168.250.200` to `192.168.250.220`, and it serves only Services with the label `pool: starfleet`.
2. Both Services share one address through the annotation `lbipam.cilium.io/sharing-key` with the value `bridge-front`.

When you finish, `bridge` and `bridge-metrics` must show the same address from the range. Do not change the ports, the selectors or the Deployment.
