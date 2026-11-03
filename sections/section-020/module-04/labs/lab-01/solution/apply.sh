#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
kubectl apply -f - <<'INGRESS'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: scout
  namespace: starfleet
spec:
  ingressClassName: cilium
  defaultBackend:
    service:
      name: scout-v1
      port:
        number: 80
  rules:
  - host: scout.starfleet.test
    http:
      paths:
      - path: /v2
        pathType: Prefix
        backend:
          service:
            name: scout-v2
            port:
              number: 80
      - path: /v1
        pathType: Prefix
        backend:
          service:
            name: scout-v1
            port:
              number: 80
INGRESS
for attempt in $(seq 1 30); do
  address="$(kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}')"
  [ -n "$address" ] && break
  sleep 3
done
sleep 15
