#!/usr/bin/env bash
# The Gateway is Programmed
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_address() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
s="$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.conditions[?(@.type=="Programmed")].status}' 2>/dev/null)"
[ "$s" = "True" ] || fail "Programmed is '$s'"
pass "gateway is programmed"
