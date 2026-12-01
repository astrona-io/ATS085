#!/usr/bin/env bash
# An HTTPS request for scout.starfleet.test is answered by scout v1
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_address() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
a="$(gateway_address)"; [ -n "$a" ] || fail "the gateway has no address"
out="$(fetch -k --resolve scout.starfleet.test:443:$a https://scout.starfleet.test/)"
[ "$out" = "scout v1" ] || fail "https request got '$out'"
pass "https goes to scout v1"
