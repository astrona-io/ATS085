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
kubectl apply -f - <<'POLICY'
apiVersion: cilium.io/v2alpha1
kind: CiliumL2AnnouncementPolicy
metadata:
  name: starfleet-l2
spec:
  serviceSelector:
    matchLabels:
      pool: starfleet
  interfaces:
  - ^eth[0-9]+
  loadBalancerIPs: true
POLICY
sleep 20
