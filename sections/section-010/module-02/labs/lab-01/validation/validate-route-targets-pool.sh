#!/usr/bin/env bash
# The HTTPRoute llama-route sends all paths to the InferencePool llama-pool
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
kind="$(kubectl -n starfleet get httproute llama-route -o jsonpath='{.spec.rules[0].backendRefs[0].kind}' 2>/dev/null)"
group="$(kubectl -n starfleet get httproute llama-route -o jsonpath='{.spec.rules[0].backendRefs[0].group}' 2>/dev/null)"
name="$(kubectl -n starfleet get httproute llama-route -o jsonpath='{.spec.rules[0].backendRefs[0].name}' 2>/dev/null)"
[ "$kind" = "InferencePool" ] || fail "backend kind is '$kind', expected InferencePool"
[ "$group" = "inference.networking.k8s.io" ] || fail "backend group is '$group'"
[ "$name" = "llama-pool" ] || fail "backend name is '$name'"
pass "the route targets the pool"
