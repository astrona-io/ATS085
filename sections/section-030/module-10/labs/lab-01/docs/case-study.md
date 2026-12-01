---
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Starting Environment

The cluster has a control plane node and two workers. The node `<cluster>-worker` carries the label `egress-node=true`. The namespace `starfleet-085-030-01-01` runs the Pods `shuttle` (labels `app=shuttle` and `egress=required`) and `decoy` (label `app=decoy`), both on `<cluster>-worker2`. Cilium 1.21.0-pre.4 runs in place of kube-proxy with the egress gateway switched on. No CiliumEgressGatewayPolicy exists.
