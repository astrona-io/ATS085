#!/usr/bin/env bash
# The agent on the node of shuttle lists an egress entry for shuttle
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
agent_pod() { kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName="$1" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null; }
client_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$'; }
gateway_node() { kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$'; }
node_ip() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null; }
pod_ip() { kubectl -n "${2:-starfleet}" get pod "$1" -o jsonpath='{.status.podIP}' 2>/dev/null; }
egress_list() { kubectl -n kube-system exec "$(agent_pod "$(client_node)")" -c cilium-agent -- cilium-dbg bpf egress list 2>/dev/null; }
ip="$(pod_ip shuttle)"; [ -n "$ip" ] || fail "shuttle has no address"
gw="$(node_ip "$(gateway_node)")"; [ -n "$gw" ] || fail "no gateway node address"
list="$(egress_list)"; [ -n "$list" ] || fail "could not read the egress table"
echo "$list" | grep "$ip" | grep -q '198.51.100.0/24' || fail "no entry for shuttle and 198.51.100.0/24"
echo "$list" | grep "$ip" | grep -q "$gw" || fail "the entry does not name the gateway $gw"
pass "entry for shuttle names the gateway"
