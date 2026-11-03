#!/usr/bin/env bash
# A request for /v2 with the host scout.starfleet.test is answered by scout v2
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
ingress_address() { kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
a="$(ingress_address)"; [ -n "$a" ] || fail "the Ingress has no address"
out="$(fetch -H 'Host: scout.starfleet.test' http://$a/v2)"
[ "$out" = "scout v2" ] || fail "request for /v2 got '$out'"
pass "/v2 goes to scout v2"
