---
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Starting Environment

The cluster has a control plane node and two workers. The node `<cluster>-worker` carries the label `egress-node=true`. The namespace `starfleet-085-030-02-01` runs the Pods `shuttle` (labels `app=shuttle` and `egress=required`) and `decoy` (label `app=decoy`), both on `<cluster>-worker2`. The CiliumEgressGatewayPolicy `starfleet-egress` selects every Pod of `starfleet-085-030-02-01` and sends `0.0.0.0/0` through the nodes labelled `egress-node=true` with the interface `eth0`.
