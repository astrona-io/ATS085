#!/usr/bin/env bash
# shuttle in west still receives answers from both clusters
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
EAST_CONTEXT="${ASTRONA_CLUSTER_EAST_CONTEXT:?ASTRONA_CLUSTER_EAST_CONTEXT is not set}"
if ! kubectl config get-contexts -o name | grep -qx "$EAST_CONTEXT"; then
  export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}:${ASTRONA_CLUSTER_EAST_KUBECONFIG:?ASTRONA_CLUSTER_EAST_KUBECONFIG is not set}"
fi
WEST_CONTEXT="$(kubectl config current-context)"
# Prints each distinct reply of 30 requests from the shuttle pod of a cluster.
replies() {
  kubectl --context "$1" -n starfleet exec shuttle -- sh -c "for i in \$(seq 1 30); do curl -s -m 3 $2; done" 2>/dev/null | sort -u
}
annotation() {
  kubectl --context "$1" -n starfleet get svc "$2" -o jsonpath="{.metadata.annotations.service\\.cilium\\.io/$3}" 2>/dev/null
}
r="$(replies "$WEST_CONTEXT" http://probe)"
echo "$r" | grep -qx 'probe from west' || fail "no answer from west"
echo "$r" | grep -qx 'probe from east' || fail "no answer from east"
pass "west client reaches both clusters"
