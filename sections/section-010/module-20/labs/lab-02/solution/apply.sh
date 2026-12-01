#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
kubectl apply -f - <<'OBJECTIVES'
apiVersion: llm-d.ai/v1
kind: InferenceObjective
metadata:
  name: chat
  namespace: starfleet
spec:
  priority: 10
  poolRefs:
  - group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
---
apiVersion: llm-d.ai/v1
kind: InferenceObjective
metadata:
  name: batch
  namespace: starfleet
spec:
  priority: -5
  poolRefs:
  - group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
OBJECTIVES
sleep 10
