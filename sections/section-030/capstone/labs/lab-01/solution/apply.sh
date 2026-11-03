#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
kubectl label node astro-ats-085-lab-030-cap-01-worker egress-node=true --overwrite
kubectl apply -f - <<'POLICY'
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: starfleet-egress
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - 198.51.100.0/24
  excludedCIDRs:
  - 198.51.100.0/28
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
POLICY
sleep 15
