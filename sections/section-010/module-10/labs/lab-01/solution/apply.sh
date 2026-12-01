#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`; testing/wait-solved.sh waits for Envoy to load the route.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-010-01-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl apply -f "$solution_directory/aiservicebackend-model-large.yaml"
kubectl apply -f "$solution_directory/aigatewayroute-starfleet-models.yaml"
