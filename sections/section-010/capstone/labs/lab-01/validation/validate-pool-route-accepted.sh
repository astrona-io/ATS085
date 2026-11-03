#!/usr/bin/env bash
# The pool route is Accepted and its references are resolved
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 30 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
poolchat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Host: pool.starfleet.test' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
conds="$(kubectl -n starfleet get httproute pool-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}' 2>/dev/null)"
echo "$conds" | grep -qx 'Accepted=True' || fail "Accepted is not True"
echo "$conds" | grep -qx 'ResolvedRefs=True' || fail "ResolvedRefs is not True"
pass "pool route conditions are True"
