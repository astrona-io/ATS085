#!/usr/bin/env bash
# An InferenceObjective named batch with priority -5 targets llama-pool
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
o="$(kubectl -n starfleet get inferenceobjective batch -o jsonpath='{.spec.priority}|{.spec.poolRefs[*].name}' 2>/dev/null)"
[ "$o" = "-5|llama-pool" ] || fail "batch objective is '$o'"
pass "batch objective found"
