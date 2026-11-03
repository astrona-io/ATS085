---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Move The Gateway Node By Changing Labels

Solve this question on: `terminal`

The policy `starfleet-egress` sends the traffic of `shuttle` to `198.51.100.0/24` through the gateway node `...-worker`, which carries the label `egress-node=true`. The node `...-worker` must be taken out of service. The Pod `shuttle` runs on `...-worker2`. The partner firewall already allows the address of `...-worker2`.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-02-02)"
```

Move the gateway role from `...-worker` to `...-worker2` with node labels only:

1. Label `...-worker2` with `egress-node=true`.
2. Remove the label `egress-node` from `...-worker`.

Do not edit or delete the policy. When you finish, the agent on `...-worker2` must list an entry for `shuttle` and `198.51.100.0/24` that names the address of `...-worker2` as the gateway.
