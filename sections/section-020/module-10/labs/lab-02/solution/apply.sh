#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
kubectl apply -f - <<'GATEWAY'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: starfleet-gateway
  namespace: starfleet
spec:
  gatewayClassName: cilium
  listeners:
  - name: http
    protocol: HTTP
    port: 80
    allowedRoutes:
      namespaces:
        from: Same
  - name: https
    protocol: HTTPS
    port: 443
    hostname: scout.starfleet.test
    tls:
      mode: Terminate
      certificateRefs:
      - kind: Secret
        name: scout-tls
    allowedRoutes:
      namespaces:
        from: Same
GATEWAY
kubectl apply -f - <<'ROUTES'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-https
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
    sectionName: https
  hostnames:
  - scout.starfleet.test
  rules:
  - backendRefs:
    - name: scout-v1
      port: 80
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-redirect
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
    sectionName: http
  hostnames:
  - scout.starfleet.test
  rules:
  - filters:
    - type: RequestRedirect
      requestRedirect:
        scheme: https
        statusCode: 301
ROUTES
sleep 20
