# Send A Pod Through The Egress Gateway

In namespace `starfleet-085-030-01-01`, the Pod `shuttle` must reach the partner network `198.51.100.0/24` from the address of the gateway node, which carries the label `egress-node=true`.

Create a `CiliumEgressGatewayPolicy` named `starfleet-egress` that:

1. selects the Pods labelled `app=shuttle` in namespace `starfleet-085-030-01-01` only;
2. sends traffic to `198.51.100.0/24`, and nothing else, through the gateway;
3. uses the nodes labelled `egress-node=true` as gateway and the interface `eth0` for the source address;
4. gives `shuttle` an egress entry on its node that names the gateway node, while the Pod `decoy` gets none.

Do not change the Pods or the node labels.
