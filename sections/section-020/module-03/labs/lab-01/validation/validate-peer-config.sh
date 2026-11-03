#!/usr/bin/env bash
# The CiliumBGPPeerConfig router has IPv4 unicast and selects advertisements with the label advertise=bgp
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
d="$(kubectl get ciliumbgppeerconfig router -o jsonpath="{.spec.families[0].afi}|{.spec.families[0].safi}|{.spec.families[0].advertisements.matchLabels.advertise}" 2>/dev/null)"
[ "$d" = "ipv4|unicast|bgp" ] || fail "peer config is '$d'"
pass "peer config found"
