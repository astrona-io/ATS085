#!/usr/bin/env bash
# The pool starfleet-pool has the block 192.168.250.200 to 192.168.250.220
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
start="$(kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{.spec.blocks[0].start}' 2>/dev/null)"
stop="$(kubectl get ciliumloadbalancerippool starfleet-pool -o jsonpath='{.spec.blocks[0].stop}' 2>/dev/null)"
[ "$start" = "192.168.250.200" ] || fail "block start is '$start'"
[ "$stop" = "192.168.250.220" ] || fail "block stop is '$stop'"
pass "pool is correct"
