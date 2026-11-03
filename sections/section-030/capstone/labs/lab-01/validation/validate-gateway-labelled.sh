#!/usr/bin/env bash
# Only the node ...-worker carries egress-node=true
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
agent_pod() { kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName="$1" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null; }
client_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$'; }
gateway_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$'; }
node_ip() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null; }
pod_ip() { kubectl -n "${2:-starfleet}" get pod "$1" -o jsonpath='{.status.podIP}' 2>/dev/null; }
egress_list() { kubectl -n kube-system exec "$(agent_pod "$(client_node)")" -c cilium-agent -- cilium-dbg bpf egress list 2>/dev/null; }
gw="$(gateway_node)"; [ -n "$gw" ] || fail "no gateway node found"
l="$(kubectl get node "$gw" -o jsonpath='{.metadata.labels.egress-node}' 2>/dev/null)"
[ "$l" = "true" ] || fail "label egress-node on $gw is '$l'"
n="$(kubectl get nodes -l egress-node=true -o name | wc -l | tr -d ' ')"
[ "$n" = "1" ] || fail "$n nodes have the label"
pass "gateway node is labelled"
