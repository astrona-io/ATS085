#!/usr/bin/env bash
# The HTTPRoute pool-route matches pool.starfleet.test, targets the InferencePool and sets a 120s timeout
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 30 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
poolchat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Host: pool.starfleet.test' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
host="$(kubectl -n starfleet get httproute pool-route -o jsonpath='{.spec.hostnames[0]}' 2>/dev/null)"
[ "$host" = "pool.starfleet.test" ] || fail "host name is '$host'"
kind="$(kubectl -n starfleet get httproute pool-route -o jsonpath='{.spec.rules[0].backendRefs[0].kind}')"
group="$(kubectl -n starfleet get httproute pool-route -o jsonpath='{.spec.rules[0].backendRefs[0].group}')"
name="$(kubectl -n starfleet get httproute pool-route -o jsonpath='{.spec.rules[0].backendRefs[0].name}')"
[ "$kind" = "InferencePool" ] && [ "$group" = "inference.networking.k8s.io" ] && [ "$name" = "llama-pool" ] || fail "backend is $group/$kind/$name"
t="$(kubectl -n starfleet get httproute pool-route -o jsonpath='{.spec.rules[0].timeouts.request}')"
[ "$t" = "120s" ] || fail "request timeout is '$t'"
pass "pool route is correct"
