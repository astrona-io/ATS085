#!/usr/bin/env bash
# shuttle receives the answer bridge from the address of the Service
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
ip="$(svc_ip)"; [ -n "$ip" ] || fail "the Service has no address"
out="$(kubectl -n starfleet exec shuttle -- curl -s -m 5 http://$ip/ 2>/dev/null || true)"
[ "$out" = "bridge" ] || fail "request got '$out'"
pass "service answers"
