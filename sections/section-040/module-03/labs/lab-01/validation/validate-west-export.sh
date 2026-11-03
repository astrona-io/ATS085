#!/usr/bin/env bash
# The ServiceExport probe exists in west and bridge does not have one
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
EAST_CONTEXT="${ASTRONA_CLUSTER_EAST_CONTEXT:?ASTRONA_CLUSTER_EAST_CONTEXT is not set}"
if ! kubectl config get-contexts -o name | grep -qx "$EAST_CONTEXT"; then
  export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}:${ASTRONA_CLUSTER_EAST_KUBECONFIG:?ASTRONA_CLUSTER_EAST_KUBECONFIG is not set}"
fi
WEST_CONTEXT="$(kubectl config current-context)"
replies() {
  kubectl --context "$1" -n starfleet exec shuttle -- sh -c "for i in \$(seq 1 30); do curl -s -m 3 $2; done" 2>/dev/null | sort -u
}
kubectl --context "$WEST_CONTEXT" -n starfleet get serviceexport probe >/dev/null 2>&1 || fail "no ServiceExport probe in west"
kubectl --context "$WEST_CONTEXT" -n starfleet get serviceexport bridge >/dev/null 2>&1 && fail "bridge must not be exported"
pass "west exports probe only"
