#!/usr/bin/env bash
# The pool starfleet-pool has the range 192.168.250.200-220 and selects the label pool=starfleet
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc "$1" -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
p="$(kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{.spec.blocks[0].start}|{.spec.blocks[0].stop}|{.spec.serviceSelector.matchLabels.pool}' 2>/dev/null)"
[ "$p" = "192.168.250.200|192.168.250.220|starfleet" ] || fail "pool is '$p'"
pass "pool found"
