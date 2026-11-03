#!/usr/bin/env bash
# From east: probe and scout show both clusters, bridge only east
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
for s in probe scout; do
  r="$(replies "$EAST_CONTEXT" http://$s)"
  echo "$r" | grep -qx "$s from west" || fail "$s: no answer from west"
  echo "$r" | grep -qx "$s from east" || fail "$s: no answer from east"
done
r="$(replies "$EAST_CONTEXT" http://bridge)"
[ "$r" = "bridge from east" ] || fail "bridge got: $r"
pass "east view is correct"
