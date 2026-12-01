#!/usr/bin/env bash
# The CiliumBGPClusterConfig starfleet-bgp selects bgp=enabled nodes and peers with ASN 65000 at the address of worker2
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
router_node="$(kubectl get nodes -o name | sed "s|node/||" | grep -- "-worker2$")"
[ -n "$router_node" ] || fail "no node worker2"
router_address="$(kubectl get node "$router_node" -o jsonpath="{.status.addresses[?(@.type==\"InternalIP\")].address}" 2>/dev/null)"
d="$(kubectl get ciliumbgpclusterconfig starfleet-bgp -o jsonpath="{.spec.nodeSelector.matchLabels.bgp}|{.spec.bgpInstances[0].localASN}|{.spec.bgpInstances[0].peers[0].peerASN}|{.spec.bgpInstances[0].peers[0].peerAddress}|{.spec.bgpInstances[0].peers[0].peerConfigRef.name}" 2>/dev/null)"
[ "$d" = "enabled|65001|65000|$router_address|router" ] || fail "cluster config is '$d'"
pass "cluster config found"
