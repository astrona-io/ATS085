#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
kubectl apply -f - <<'OBJECTIVES'
apiVersion: inference.networking.x-k8s.io/v1alpha2
kind: InferenceObjective
metadata:
  name: chat
  namespace: starfleet
spec:
  priority: 10
  poolRef:
    group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
---
apiVersion: inference.networking.x-k8s.io/v1alpha2
kind: InferenceObjective
metadata:
  name: batch
  namespace: starfleet
spec:
  priority: -5
  poolRef:
    group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
OBJECTIVES
sleep 10
