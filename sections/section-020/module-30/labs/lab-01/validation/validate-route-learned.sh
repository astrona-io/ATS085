#!/usr/bin/env bash
# The router has a BGP route for the address of the Service bridge
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
address="$(kubectl -n starfleet get svc bridge -o jsonpath="{.status.loadBalancer.ingress[0].ip}" 2>/dev/null)"
[ -n "$address" ] || fail "bridge has no address"
routes="$(kubectl -n bgp exec frr -- vtysh -c "show bgp ipv4 unicast" 2>/dev/null)"
echo "$routes" | grep -q "$address/32" || fail "no route for $address/32 on the router"
pass "router learned $address/32"
