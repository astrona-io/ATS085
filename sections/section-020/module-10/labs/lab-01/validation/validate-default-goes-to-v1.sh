#!/usr/bin/env bash
# A request for / is answered by scout v1
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
a="$(gw_addr)"; [ -n "$a" ] || fail "the gateway has no address"
out="$(get http://$a/)"
[ "$out" = "scout v1" ] || fail "request for / got '$out'"
pass "default goes to scout v1"
