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
POOL
kubectl apply -f - <<'POLICY'
apiVersion: cilium.io/v2alpha1
kind: CiliumL2AnnouncementPolicy
metadata:
  name: starfleet-l2
spec:
  interfaces:
  - ^eth[0-9]+
  loadBalancerIPs: true
POLICY
kubectl apply -f - <<'ROUTE'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-route
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /v2
    backendRefs:
    - name: scout-v2
      port: 80
  - backendRefs:
    - name: scout-v1
      port: 80
ROUTE
sleep 25
