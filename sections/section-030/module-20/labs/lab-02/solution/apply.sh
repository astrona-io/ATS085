#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-030-02-02}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
CLUSTER=$(kubectl get nodes -o name | sed -n 's|^node/\(.*\)-control-plane$|\1|p')
kubectl label node "$CLUSTER-worker2" egress-node=true --overwrite
kubectl label node "$CLUSTER-worker" egress-node-
