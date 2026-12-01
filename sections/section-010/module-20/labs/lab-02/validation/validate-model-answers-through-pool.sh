#!/usr/bin/env bash
# shuttle receives HTTP 200 for starfleet-llama through the gateway
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
out="$(chat starfleet-llama)"; code="$(echo "$out" | tail -n1)"
[ "$code" = "200" ] || fail "the request returned '$code'"
pass "request answered"
