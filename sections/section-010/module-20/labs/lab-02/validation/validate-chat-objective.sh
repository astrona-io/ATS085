#!/usr/bin/env bash
# An InferenceObjective named chat with priority 10 targets llama-pool
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
o="$(kubectl -n starfleet get inferenceobjective chat -o jsonpath='{.spec.priority}|{.spec.poolRefs[*].name}' 2>/dev/null)"
[ "$o" = "10|llama-pool" ] || fail "chat objective is '$o'"
pass "chat objective found"
