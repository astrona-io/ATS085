---
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Starting Environment

The cluster has a control plane node and two workers. The node `<cluster>-worker` carries the label `egress-node=true`. The namespace `starfleet-085-030-02-02` runs the Pod `shuttle` (labels `app=shuttle` and `egress=required`) on `<cluster>-worker2`. The CiliumEgressGatewayPolicy `starfleet-egress` selects `shuttle`, sends `198.51.100.0/24` through the nodes labelled `egress-node=true` and uses the interface `eth0`.
