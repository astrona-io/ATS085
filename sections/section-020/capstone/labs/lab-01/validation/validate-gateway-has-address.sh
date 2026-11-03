#!/usr/bin/env bash
# The Gateway has an address inside the range
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
ip="$(gw_addr)"; [ -n "$ip" ] || fail "the Gateway has no address"
last="${ip##*.}"; prefix="${ip%.*}"
[ "$prefix" = "192.168.250" ] && [ "$last" -ge 200 ] && [ "$last" -le 220 ] || fail "address $ip is outside the range"
pass "address is $ip"
