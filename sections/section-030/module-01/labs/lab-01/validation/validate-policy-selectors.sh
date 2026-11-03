#!/usr/bin/env bash
# The policy selects the Pods with app=shuttle in the namespace starfleet
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
agent_pod() { kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName="$1" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null; }
client_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$'; }
gateway_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$'; }
node_ip() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null; }
pod_ip() { kubectl -n "${2:-starfleet}" get pod "$1" -o jsonpath='{.status.podIP}' 2>/dev/null; }
egress_list() { kubectl -n kube-system exec "$(agent_pod "$(client_node)")" -c cilium-agent -- cilium-dbg bpf egress list 2>/dev/null; }
app="$(kubectl get ciliumegressgatewaypolicy starfleet-egress -o jsonpath='{.spec.selectors[0].podSelector.matchLabels.app}' 2>/dev/null)"
[ "$app" = "shuttle" ] || fail "selector app is '$app'"
ns="$(kubectl get ciliumegressgatewaypolicy starfleet-egress -o jsonpath='{.spec.selectors[0].podSelector.matchLabels.io\.kubernetes\.pod\.namespace}')"
[ "$ns" = "starfleet" ] || fail "selector namespace is '$ns'"
pass "pod selector is correct"
