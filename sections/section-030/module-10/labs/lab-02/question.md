# Combine A Wide Egress Policy With A Specific One

In namespace `starfleet-085-030-01-02`, all traffic of the Pod `shuttle` must leave through the gateway node (label `egress-node=true`), except traffic inside the cluster. The Pod `decoy` may use the gateway only for the partner network `198.51.100.0/24`.

Create two `CiliumEgressGatewayPolicy` objects, both with the gateway nodes labelled `egress-node=true` and the interface `eth0`:

1. `shuttle-wide` selects only `app=shuttle` in `starfleet-085-030-01-02`, sends `0.0.0.0/0` through the gateway and excludes the Pod network `10.244.0.0/16`, the Service network `10.96.0.0/12` and the network of the node addresses;
2. `decoy-partner` selects only `app=decoy` in `starfleet-085-030-01-02` and sends only `198.51.100.0/24` through the gateway;
3. the egress table on the node of the Pods has a `0.0.0.0/0` row for `shuttle`;
4. the same table has a `198.51.100.0/24` row for `decoy` and no `0.0.0.0/0` row for it.

Do not change the Pods or the node labels.
