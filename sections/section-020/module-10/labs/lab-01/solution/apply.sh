#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-020-01-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl apply -f "$solution_directory/ciliumloadbalancerippool-gateway-fixed.yaml"
# kubectl apply removes spec.infrastructure, because the file no longer lists it.
kubectl apply -f "$solution_directory/gateway-starfleet-gateway.yaml"
