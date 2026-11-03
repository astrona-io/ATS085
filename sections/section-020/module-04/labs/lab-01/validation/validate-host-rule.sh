#!/usr/bin/env bash
# The Ingress has the host scout.starfleet.test with a path to scout-v2
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
ingress_address() { kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
host="$(kubectl -n starfleet get ingress scout -o jsonpath='{.spec.rules[*].host}' 2>/dev/null)"
echo "$host" | grep -qw 'scout.starfleet.test' || fail "host rule missing"
backends="$(kubectl -n starfleet get ingress scout -o jsonpath='{.spec.rules[*].http.paths[*].backend.service.name}' 2>/dev/null)"
echo "$backends" | grep -qw 'scout-v2' || fail "no path sends to scout-v2"
pass "host rule found"
