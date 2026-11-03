#!/usr/bin/env bash
# A request for / returns scout v1
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
ip="$(gw_addr)"; [ -n "$ip" ] || fail "the Gateway has no address"
out="$(get http://$ip/)"
[ "$out" = "scout v1" ] || fail "request got '$out'"
pass "default goes to scout-v1"
