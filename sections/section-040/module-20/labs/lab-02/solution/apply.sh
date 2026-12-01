#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
EAST_CONTEXT="${ASTRONA_CLUSTER_EAST_CONTEXT:?ASTRONA_CLUSTER_EAST_CONTEXT is not set}"
if ! kubectl config get-contexts -o name | grep -qx "$EAST_CONTEXT"; then
  export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}:${ASTRONA_CLUSTER_EAST_KUBECONFIG:?ASTRONA_CLUSTER_EAST_KUBECONFIG is not set}"
fi
WEST_CONTEXT="$(kubectl config current-context)"
kubectl --context "$EAST_CONTEXT" -n starfleet annotate svc scout service.cilium.io/global=true --overwrite
kubectl --context "$EAST_CONTEXT" -n starfleet annotate svc bridge service.cilium.io/globl- service.cilium.io/global=true --overwrite
sleep 20
