#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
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
        value: /
    backendRefs:
    - name: scout-v1
      port: 80
  - matches:
    - path:
        type: PathPrefix
        value: /canary
    backendRefs:
    - name: scout-v2
      port: 80
  - matches:
    - headers:
      - name: x-team
        value: bridge
    backendRefs:
    - name: scout-v2
      port: 80
ROUTE
sleep 15
