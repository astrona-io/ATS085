#!/usr/bin/env bash
# The route starfleet-models records the total token count as llm_total_token
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
t="$(kubectl -n starfleet get aigatewayroute starfleet-models -o jsonpath='{range .spec.llmRequestCosts[*]}{.metadataKey}={.type}{"\n"}{end}' 2>/dev/null)"
echo "$t" | grep -qx 'llm_total_token=TotalToken' || fail "llm_total_token with type TotalToken not found"
pass "total token cost is recorded"
