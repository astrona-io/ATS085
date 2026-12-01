# Build An Egress Path For One Team

The team in namespace `starfleet-085-030-cap-01` needs a fixed source address for the partner network `198.51.100.0/24`. The node `<cluster>-worker` is to be the gateway; no node is labelled and no egress policy exists yet. The Pod `dock` in namespace `harbor-085-030-cap-01` carries the same label `app=shuttle` as the team's Pod `shuttle`.

1. Label the node `<cluster>-worker`, and only that node, with `egress-node=true`.
2. Create a `CiliumEgressGatewayPolicy` named `starfleet-egress` that selects the Pods labelled `app=shuttle` in namespace `starfleet-085-030-cap-01` only.
3. The policy sends `198.51.100.0/24` through the gateway, except `198.51.100.0/28`, which must leave from the node of the Pod.
4. The gateway is the nodes labelled `egress-node=true`, with the source address of the interface `eth0`.
5. The egress table on `<cluster>-worker2` has a row for `shuttle` that names `<cluster>-worker`, and no row for `decoy` or `dock`.

`<cluster>` is the prefix of the node names. Do not change the Pods.
