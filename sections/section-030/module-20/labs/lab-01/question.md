# Narrow An Egress Policy

The policy `starfleet-egress` sends the traffic of every Pod in namespace `starfleet-085-030-02-01` to every destination through the gateway node. Only Pods labelled `egress=required` need the gateway, and only for the partner network.

Change `starfleet-egress` so that:

1. it selects only the Pods labelled `egress=required` in namespace `starfleet-085-030-02-01`;
2. its destination is only `198.51.100.0/24`, and the range `198.51.100.0/28` is excluded;
3. the egress table on the node of the Pods has a `198.51.100.0/24` row for `shuttle` and no `0.0.0.0/0` row;
4. the Pod `decoy` has no row in that table.

Keep the gateway selector `egress-node=true` and the interface `eth0`. Do not create a second policy or change the Pods.
