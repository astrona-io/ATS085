#!/usr/bin/env bash
# The Service bridge has an address inside the range
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
ip="$(svc_ip)"; [ -n "$ip" ] || fail "the Service has no address"
last="${ip##*.}"; prefix="${ip%.*}"
[ "$prefix" = "192.168.250" ] && [ "$last" -ge 200 ] && [ "$last" -le 220 ] || fail "address $ip is outside the range"
pass "address is $ip"
