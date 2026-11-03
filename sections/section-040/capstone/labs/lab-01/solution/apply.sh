#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
EAST_CONTEXT="${ASTRONA_CLUSTER_EAST_CONTEXT:?ASTRONA_CLUSTER_EAST_CONTEXT is not set}"
if ! kubectl config get-contexts -o name | grep -qx "$EAST_CONTEXT"; then
  export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}:${ASTRONA_CLUSTER_EAST_KUBECONFIG:?ASTRONA_CLUSTER_EAST_KUBECONFIG is not set}"
fi
WEST_CONTEXT="$(kubectl config current-context)"
for c in "$WEST_CONTEXT" "$EAST_CONTEXT"; do
  for s in probe scout bridge; do
    kubectl --context "$c" -n starfleet annotate svc "$s" service.cilium.io/global=true --overwrite
  done
done
kubectl --context "$WEST_CONTEXT" -n starfleet annotate svc scout service.cilium.io/affinity=local --overwrite
kubectl --context "$WEST_CONTEXT" -n starfleet annotate svc bridge service.cilium.io/shared=false --overwrite
sleep 25
