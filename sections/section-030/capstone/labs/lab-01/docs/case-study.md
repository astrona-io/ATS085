---
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Starting Environment

The cluster has a control plane node and two workers; no node carries the label `egress-node`. The namespace `starfleet-085-030-cap-01` runs the Pods `shuttle` (label `app=shuttle`) and `decoy` (label `app=decoy`). The namespace `harbor-085-030-cap-01` runs the Pod `dock`, which also carries `app=shuttle`. All three Pods run on `<cluster>-worker2`. Cilium 1.21.0-pre.4 runs in place of kube-proxy with the egress gateway switched on. No CiliumEgressGatewayPolicy exists.
