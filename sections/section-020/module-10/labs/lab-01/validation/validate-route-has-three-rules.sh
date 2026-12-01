#!/usr/bin/env bash
# The route attaches to starfleet-gateway and has a path rule and a header rule
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
p="$(kubectl -n starfleet get httproute scout-route -o jsonpath='{.spec.parentRefs[0].name}' 2>/dev/null)"
[ "$p" = "starfleet-gateway" ] || fail "parent is '$p'"
paths="$(kubectl -n starfleet get httproute scout-route -o jsonpath='{range .spec.rules[*]}{.matches[0].path.value}{"\n"}{end}')"
echo "$paths" | grep -qx '/canary' || fail "no rule matches the path /canary"
hdr="$(kubectl -n starfleet get httproute scout-route -o jsonpath='{range .spec.rules[*]}{.matches[0].headers[0].name}={.matches[0].headers[0].value}{"\n"}{end}')"
echo "$hdr" | grep -qx 'x-team=bridge' || fail "no rule matches the header x-team: bridge"
pass "rules are present"
