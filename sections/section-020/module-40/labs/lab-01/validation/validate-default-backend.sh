#!/usr/bin/env bash
# A request for another host is answered by scout v1 through the default backend
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
ingress_address() { kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
a="$(ingress_address)"; [ -n "$a" ] || fail "the Ingress has no address"
out="$(fetch -H 'Host: other.starfleet.test' http://$a/v2)"
[ "$out" = "scout v1" ] || fail "request for another host got '$out'"
pass "default backend answers scout v1"
