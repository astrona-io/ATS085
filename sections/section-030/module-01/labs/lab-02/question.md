---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Combine A Wide Egress Policy With A Specific One

Solve this question on: `terminal`

The gateway node `...-worker` carries the label `egress-node=true`. The node `...-worker2` runs two Pods in `starfleet`: `shuttle` with the label `app=shuttle` and `decoy` with the label `app=decoy`. Cilium has the egress gateway enabled and no policy exists. All traffic of `shuttle` must leave through the gateway, except traffic to nodes, Pods and Services. The `decoy` Pod may use the gateway only for the partner network `198.51.100.0/24`.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-030-01-02)"
```

Create two `CiliumEgressGatewayPolicy` objects:

1. `shuttle-wide` selects the Pods with the label `app=shuttle` in `starfleet`. Its destination is `0.0.0.0/0`, and it excludes at least the Pod network `10.244.0.0/16`, the Service network `10.96.0.0/12` and the network of the node addresses.
2. `decoy-partner` selects the Pods with the label `app=decoy` in `starfleet`. Its destination is `198.51.100.0/24` only.

Both policies use the nodes with the label `egress-node=true` as gateway and the interface `eth0`. When you finish, the agent on `...-worker2` must list an entry for `shuttle` with `0.0.0.0/0` and an entry for `decoy` with `198.51.100.0/24`. Do not change the Pods or the node labels.
