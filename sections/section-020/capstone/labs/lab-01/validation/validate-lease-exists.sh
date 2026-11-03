#!/usr/bin/env bash
# A lease with the prefix cilium-l2announce- exists
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gw_addr() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
get() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
kubectl -n kube-system get lease -o name 2>/dev/null | grep -q 'cilium-l2announce-' || fail "no cilium-l2announce lease"
pass "lease exists"
