#!/usr/bin/env bash
# The policy shuttle-wide sends 0.0.0.0/0 through the gateway and excludes the Pod network
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
agent_pod() { kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName="$1" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null; }
client_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$'; }
gateway_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$'; }
node_ip() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null; }
pod_ip() { kubectl -n "${2:-starfleet}" get pod "$1" -o jsonpath='{.status.podIP}' 2>/dev/null; }
egress_list() { kubectl -n kube-system exec "$(agent_pod "$(client_node)")" -c cilium-agent -- cilium-dbg bpf egress list 2>/dev/null; }
d="$(kubectl get ciliumegressgatewaypolicy shuttle-wide -o jsonpath='{.spec.destinationCIDRs[*]}|{.spec.excludedCIDRs[*]}' 2>/dev/null)"
echo "$d" | grep -q '^0.0.0.0/0|' || fail "destination is not 0.0.0.0/0: $d"
echo "$d" | grep -q '10.244.0.0/16' || fail "the Pod network is not excluded: $d"
pass "wide policy found"
