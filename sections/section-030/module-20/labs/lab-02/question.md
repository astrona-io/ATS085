# Move The Gateway Node By Changing Labels

The policy `starfleet-egress` sends the traffic of the Pod `shuttle` (namespace `starfleet-085-030-02-02`) to `198.51.100.0/24` through the node `<cluster>-worker`, which carries the label `egress-node=true`. That node must go out of service. The partner firewall already allows the address of `<cluster>-worker2`.

Move the gateway role with node labels only:

1. label the node `<cluster>-worker2` with `egress-node=true`;
2. remove the label `egress-node` from `<cluster>-worker`, so only `<cluster>-worker2` carries it;
3. the egress row for `shuttle` and `198.51.100.0/24` names the address of `<cluster>-worker2` as the gateway.

`<cluster>` is the prefix of the node names. Do not edit or delete the policy, and do not change the Pod.
