#!/usr/bin/env bash
# A request for /v2 returns scout v2
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
ip="$(gw_addr)"; [ -n "$ip" ] || fail "the Gateway has no address"
out="$(get http://$ip/v2)"
[ "$out" = "scout v2" ] || fail "request got '$out'"
pass "path goes to scout-v2"
