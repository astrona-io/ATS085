#!/usr/bin/env bash
# The Ingress scout uses the class cilium and has an address
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
ingress_address() { kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
class="$(kubectl -n starfleet get ingress scout -o jsonpath='{.spec.ingressClassName}' 2>/dev/null)"
[ "$class" = "cilium" ] || fail "ingressClassName is '$class'"
[ -n "$(ingress_address)" ] || fail "the Ingress has no address"
pass "Ingress uses cilium and has an address"
