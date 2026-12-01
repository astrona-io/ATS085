#!/usr/bin/env bash
# The cluster west has a CiliumNetworkPolicy for probe that allows shuttle of the cluster west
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
c="$(kubectl --context "$WEST_CONTEXT" -n starfleet get ciliumnetworkpolicy -o jsonpath='{range .items[*]}{.spec.endpointSelector.matchLabels.app}|{.spec.ingress[*].fromEndpoints[*].matchLabels.io\.cilium\.k8s\.policy\.cluster}{"\n"}{end}' 2>/dev/null)"
echo "$c" | grep -qx 'probe|west' || fail "west policy is '$c'"
pass "west policy found"
