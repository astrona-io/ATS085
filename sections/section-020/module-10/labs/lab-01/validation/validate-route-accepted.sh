#!/usr/bin/env bash
# The HTTPRoute scout-route is Accepted and its references are resolved
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
conds="$(kubectl -n starfleet get httproute scout-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}' 2>/dev/null)"
echo "$conds" | grep -qx 'Accepted=True' || fail "Accepted is not True"
echo "$conds" | grep -qx 'ResolvedRefs=True' || fail "ResolvedRefs is not True"
pass "route conditions are True"
