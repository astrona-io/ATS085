---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Build An Egress Path For One Team

Solve this question on: `terminal`

The cluster has two worker nodes. The node `...-worker` is meant to be the egress gateway, and the node `...-worker2` runs three Pods: `shuttle` and `decoy` in the namespace `starfleet`, and `dock` in the namespace `harbor`. The Pods `shuttle` and `dock` both carry the label `app=shuttle`. Cilium has the egress gateway enabled, no node is labelled and no policy exists.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-cap-01)"
```

Build the egress path for the team in `starfleet`:

1. Label the node `...-worker` with `egress-node=true`.
2. Create a `CiliumEgressGatewayPolicy` named `starfleet-egress` that selects the Pods with the label `app=shuttle` in the namespace `starfleet` only.
3. The policy sends traffic to `198.51.100.0/24` through the gateway, except traffic to `198.51.100.0/28`, which must leave from the node of the Pod.
4. The gateway is the node with the label `egress-node=true`, and the source address comes from the interface `eth0`.

When you finish, the agent on `...-worker2` must list an entry for `shuttle` that names `...-worker` as the gateway. `decoy` and `dock` must have no entry. Do not change the Pods.
