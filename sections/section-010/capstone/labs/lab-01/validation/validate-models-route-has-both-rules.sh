#!/usr/bin/env bash
# The AIGatewayRoute routes both models by the x-ai-eg-model header
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 30 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
poolchat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Host: pool.starfleet.test' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
values="$(kubectl -n starfleet get aigatewayroute starfleet-models -o jsonpath='{range .spec.rules[*]}{.matches[0].headers[0].name}={.matches[0].headers[0].value}:{.backendRefs[0].name}{"\n"}{end}' 2>/dev/null)"
echo "$values" | grep -qx 'x-ai-eg-model=starfleet-small:model-small' || fail "no rule sends starfleet-small to model-small"
echo "$values" | grep -qx 'x-ai-eg-model=starfleet-large:model-large' || fail "no rule sends starfleet-large to model-large"
pass "both model rules exist"
