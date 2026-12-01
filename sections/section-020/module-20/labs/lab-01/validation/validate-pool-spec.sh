#!/usr/bin/env bash
# The pool starfleet-pool has the block 192.168.250.200 to 192.168.250.220 and selects pool=starfleet
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
start="$(kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{.spec.blocks[0].start}' 2>/dev/null)"
stop="$(kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{.spec.blocks[0].stop}' 2>/dev/null)"
[ "$start" = "192.168.250.200" ] || fail "block start is '$start'"
[ "$stop" = "192.168.250.220" ] || fail "block stop is '$stop'"
sel="$(kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{.spec.serviceSelector.matchLabels.pool}')"
[ "$sel" = "starfleet" ] || fail "selector pool is '$sel'"
pass "pool is correct"
