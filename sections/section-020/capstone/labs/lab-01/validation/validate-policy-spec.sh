#!/usr/bin/env bash
# The policy announces load balancer addresses on ^eth[0-9]+
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
lb="$(kubectl get ciliuml2announcementpolicy starfleet-l2 -o jsonpath='{.spec.loadBalancerIPs}' 2>/dev/null)"
[ "$lb" = "true" ] || fail "loadBalancerIPs is '$lb'"
ifs="$(kubectl get ciliuml2announcementpolicy starfleet-l2 -o jsonpath='{.spec.interfaces[0]}')"
[ "$ifs" = '^eth[0-9]+' ] || fail "interface expression is '$ifs'"
pass "policy is correct"
