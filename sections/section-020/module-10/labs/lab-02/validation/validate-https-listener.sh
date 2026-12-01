#!/usr/bin/env bash
# The Gateway has a listener named https on port 443 that terminates TLS with the Secret scout-tls
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_address() { kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}' 2>/dev/null; }
fetch() { kubectl -n starfleet exec shuttle -- curl -s -m 5 "$@" 2>/dev/null || true; }
l="$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{range .spec.listeners[*]}{.name}|{.port}|{.protocol}|{.tls.mode}|{.tls.certificateRefs[0].name}{"\n"}{end}' 2>/dev/null)"
echo "$l" | grep -qx 'https|443|HTTPS|Terminate|scout-tls' || fail "listener not found: $l"
pass "https listener found"
