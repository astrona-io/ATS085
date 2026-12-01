#!/usr/bin/env bash
# The name probe.starfleet.svc.clusterset.local is answered by both clusters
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
r="$(replies "$WEST_CONTEXT" http://probe.starfleet.svc.clusterset.local)"
echo "$r" | grep -qx 'probe from west' || fail "no answer from west"
echo "$r" | grep -qx 'probe from east' || fail "no answer from east"
pass "clusterset name reaches both clusters"
