#!/usr/bin/env bash
# A plain HTTP request is redirected to HTTPS with status 301
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_address() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
a="$(gateway_address)"; [ -n "$a" ] || fail "the gateway has no address"
out="$(fetch -s -o /dev/null -w '%{http_code} %{redirect_url}' -H 'Host: scout.starfleet.test' http://$a/)"
case "$out" in 301\ https://*) pass "http is redirected: $out";; *) fail "http request got '$out'";; esac
