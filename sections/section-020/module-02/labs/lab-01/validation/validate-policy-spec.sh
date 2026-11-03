#!/usr/bin/env bash
# The announcement policy announces load balancer addresses of Services with pool=starfleet
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
lb="$(kubectl get ciliuml2announcementpolicy starfleet-l2 -o jsonpath='{.spec.loadBalancerIPs}' 2>/dev/null)"
[ "$lb" = "true" ] || fail "loadBalancerIPs is '$lb'"
sel="$(kubectl get ciliuml2announcementpolicy starfleet-l2 -o jsonpath='{.spec.serviceSelector.matchLabels.pool}')"
[ "$sel" = "starfleet" ] || fail "selector pool is '$sel'"
ifs="$(kubectl get ciliuml2announcementpolicy starfleet-l2 -o jsonpath='{.spec.interfaces[0]}')"
[ "$ifs" = '^eth[0-9]+' ] || fail "interface expression is '$ifs'"
pass "policy is correct"
