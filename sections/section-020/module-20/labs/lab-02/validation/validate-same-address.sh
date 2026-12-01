#!/usr/bin/env bash
# Both Services have the same address from the range
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc "$1" -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
a="$(svc_ip bridge)"; b="$(svc_ip bridge-metrics)"
[ -n "$a" ] || fail "bridge has no address"
[ "$a" = "$b" ] || fail "addresses differ: '$a' and '$b'"
case "$a" in 192.168.250.*) pass "both use $a";; *) fail "address $a is outside the range";; esac
