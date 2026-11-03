#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
kubectl apply -f - <<'POOL'
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: starfleet-pool
spec:
  blocks:
  - start: 192.168.250.200
    stop: 192.168.250.220
  serviceSelector:
    matchLabels:
      pool: starfleet
POOL
kubectl -n starfleet annotate svc bridge bridge-metrics lbipam.cilium.io/sharing-key=bridge-front --overwrite
sleep 15
