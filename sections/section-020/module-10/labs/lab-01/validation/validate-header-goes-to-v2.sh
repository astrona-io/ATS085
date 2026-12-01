#!/usr/bin/env bash
# A request with the header x-team: bridge is answered by scout v2
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
a="$(gw_addr)"; [ -n "$a" ] || fail "the gateway has no address"
out="$(get -H 'x-team: bridge' http://$a/)"
[ "$out" = "scout v2" ] || fail "request with the header got '$out'"
pass "header rule works"
