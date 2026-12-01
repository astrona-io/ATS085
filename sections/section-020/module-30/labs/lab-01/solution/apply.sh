#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-020-03-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
cluster="${ASTRONA_KIND_CLUSTER:-astro-ats-085-lab-020-03-01}"
solution_directory="$(cd "$(dirname "$0")" && pwd)"
router_address="$(kubectl get node "$cluster-worker2" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')"
kubectl apply -f "$solution_directory/peer-config.yaml"
sed "s/ROUTER_ADDRESS/$router_address/" "$solution_directory/cluster-config.yaml" | kubectl apply -f -
kubectl apply -f "$solution_directory/advertisement.yaml"
