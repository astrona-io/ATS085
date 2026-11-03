#!/usr/bin/env bash
# An AIServiceBackend model-large with the OpenAI schema points at the Backend model-large
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 30 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
poolchat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Host: pool.starfleet.test' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
schema="$(kubectl -n starfleet get aiservicebackend model-large -o jsonpath='{.spec.schema.name}' 2>/dev/null)"
[ "$schema" = "OpenAI" ] || fail "AIServiceBackend model-large is missing or has schema '$schema'"
target="$(kubectl -n starfleet get aiservicebackend model-large -o jsonpath='{.spec.backendRef.name}')"
[ "$target" = "model-large" ] || fail "backendRef points at '$target'"
pass "AIServiceBackend model-large exists"
