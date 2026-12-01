#!/usr/bin/env bash
# A lease for the Service exists with the prefix cilium-l2announce-
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
kubectl -n kube-system get lease -o name 2>/dev/null | grep -q 'cilium-l2announce-.*bridge' || fail "no lease for the Service bridge"
pass "lease exists"
