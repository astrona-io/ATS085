#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-020-02-02}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
# Set the key before the pool exists, so the operator gives both Services one address at once.
kubectl -n starfleet-085-020-02-02 annotate service bridge bridge-metrics lbipam.cilium.io/sharing-key=bridge-front --overwrite
kubectl apply -f "$solution_directory/pool.yaml"
