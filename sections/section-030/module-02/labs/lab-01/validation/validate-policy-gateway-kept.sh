#!/usr/bin/env bash
# The gateway selector and the interface are unchanged
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
agent_pod() { kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName="$1" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null; }
client_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$'; }
gateway_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$'; }
node_ip() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null; }
pod_ip() { kubectl -n "${2:-starfleet}" get pod "$1" -o jsonpath='{.status.podIP}' 2>/dev/null; }
egress_list() { kubectl -n kube-system exec "$(agent_pod "$(client_node)")" -c cilium-agent -- cilium-dbg bpf egress list 2>/dev/null; }
sel="$(kubectl get ciliumegressgatewaypolicy starfleet-egress -o jsonpath='{.spec.egressGateway.nodeSelector.matchLabels.egress-node}' 2>/dev/null)"
[ "$sel" = "true" ] || fail "node selector egress-node is '$sel'"
ifc="$(kubectl get ciliumegressgatewaypolicy starfleet-egress -o jsonpath='{.spec.egressGateway.interface}')"
[ "$ifc" = "eth0" ] || fail "interface is '$ifc'"
n="$(kubectl get ciliumegressgatewaypolicy -o name | wc -l | tr -d ' ')"
[ "$n" = "1" ] || fail "there are $n policies"
pass "gateway block is kept"
