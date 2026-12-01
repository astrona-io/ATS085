#!/usr/bin/env bash
# The rule has a request timeout of 120 seconds
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
t="$(kubectl -n starfleet get httproute llama-route -o jsonpath='{.spec.rules[0].timeouts.request}' 2>/dev/null)"
[ "$t" = "120s" ] || fail "request timeout is '$t', expected 120s"
pass "request timeout is 120s"
