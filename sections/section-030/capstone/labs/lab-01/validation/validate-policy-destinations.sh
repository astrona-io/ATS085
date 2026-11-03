#!/usr/bin/env bash
# The destination is 198.51.100.0/24 and 198.51.100.0/28 is excluded
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
agent_pod() { kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName="$1" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null; }
client_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$'; }
gateway_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$'; }
node_ip() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null; }
pod_ip() { kubectl -n "${2:-starfleet}" get pod "$1" -o jsonpath='{.status.podIP}' 2>/dev/null; }
egress_list() { kubectl -n kube-system exec "$(agent_pod "$(client_node)")" -c cilium-agent -- cilium-dbg bpf egress list 2>/dev/null; }
cidrs="$(kubectl get ciliumegressgatewaypolicy starfleet-egress -o jsonpath='{.spec.destinationCIDRs[*]}' 2>/dev/null)"
[ "$cidrs" = "198.51.100.0/24" ] || fail "destinationCIDRs is '$cidrs'"
ex="$(kubectl get ciliumegressgatewaypolicy starfleet-egress -o jsonpath='{.spec.excludedCIDRs[*]}')"
[ "$ex" = "198.51.100.0/28" ] || fail "excludedCIDRs is '$ex'"
pass "destinations are correct"
