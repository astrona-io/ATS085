---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Narrow An Egress Policy

Solve this question on: `terminal`

The policy `starfleet-egress` sends the traffic of every Pod in the namespace `starfleet` to every destination through the gateway node, which carries the label `egress-node=true`. The Pods `shuttle` (labels `app=shuttle` and `egress=required`) and `decoy` (label `app=decoy`) run on the node `...-worker2`.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-02-01)"
```

Change the policy `starfleet-egress` so that:

1. It selects only the Pods with the label `egress=required` in the namespace `starfleet`.
2. Its destination is only `198.51.100.0/24`.
3. The range `198.51.100.0/28` is excluded from it.
4. It keeps the gateway selector `egress-node=true` and the interface `eth0`.

When you finish, the agent on `...-worker2` must list an entry for `shuttle` with the destination `198.51.100.0/24`, and `decoy` must have no entry. Do not create a second policy and do not change the Pods.
