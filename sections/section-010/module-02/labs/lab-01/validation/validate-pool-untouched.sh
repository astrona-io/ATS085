#!/usr/bin/env bash
# The pool still selects three ready model servers behind the endpoint picker
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
gateway_host() { kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}'; }
chat() { kubectl -n starfleet exec shuttle -- curl -s -m 60 -w '\n%{http_code}' -H 'Content-Type: application/json' -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}" "http://$(gateway_host).starfleet:80/v1/chat/completions" 2>/dev/null || true; }
ready="$(kubectl -n starfleet get deployment llama-pool -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
[ "$ready" = "3" ] || fail "llama-pool has '$ready' ready replicas, expected 3"
epp="$(kubectl -n starfleet get deployment llama-pool-epp -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
[ "$epp" = "1" ] || fail "the endpoint picker is not ready"
pass "pool and picker are ready"
