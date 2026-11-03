---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Send A Pod Through The Egress Gateway

Solve this question on: `terminal`

The cluster has the gateway node `...-worker`, which carries the label `egress-node=true`, and the node `...-worker2`, which runs two Pods in the namespace `starfleet`: `shuttle` with the label `app=shuttle`, and `decoy` with the label `app=decoy`. Cilium has the egress gateway enabled, and no policy exists.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-01-01)"
```

Create a `CiliumEgressGatewayPolicy` named `starfleet-egress` with these properties:

1. It selects the Pods with the label `app=shuttle` in the namespace `starfleet` only.
2. Its destination is the CIDR `198.51.100.0/24`.
3. Its gateway is the node with the label `egress-node=true`, and it uses the interface `eth0` for the source address.

When you finish, the agent on `...-worker2` must list an egress entry for `shuttle` that names the gateway node, and `decoy` must have no entry. Do not change the Pods or the node labels.
