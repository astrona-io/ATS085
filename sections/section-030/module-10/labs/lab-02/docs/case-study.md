---
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Starting Environment

The cluster has a control plane node and two workers. The node `<cluster>-worker` carries the label `egress-node=true`. The namespace `starfleet-085-030-01-02` runs the Pods `shuttle` (labels `app=shuttle` and `egress=required`) and `decoy` (label `app=decoy`), both on `<cluster>-worker2`. The Pod network is `10.244.0.0/16` and the Service network is `10.96.0.0/12`. Cilium 1.21.0-pre.4 runs in place of kube-proxy with the egress gateway switched on. No CiliumEgressGatewayPolicy exists.
