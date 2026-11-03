#!/usr/bin/env bash
# The router shows its session with the node as Established
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
summary="$(kubectl -n bgp exec frr -- vtysh -c "show bgp summary json" 2>/dev/null)"
[ -n "$summary" ] || fail "could not read the router"
echo "$summary" | tr -d " \n" | grep -q "\"state\":\"Established\"" || fail "the session is not Established"
pass "session is established"
