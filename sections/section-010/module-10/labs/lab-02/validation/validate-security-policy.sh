#!/usr/bin/env bash
# A BackendSecurityPolicy of type APIKey uses the Secret model-large-key for model-large
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
policies="$(kubectl -n starfleet get backendsecuritypolicy -o jsonpath='{range .items[*]}{.spec.type}|{.spec.apiKey.secretRef.name}|{.spec.targetRefs[*].name}{"\n"}{end}' 2>/dev/null)"
echo "$policies" | grep -qx 'APIKey|model-large-key|model-large' || fail "no matching BackendSecurityPolicy: $policies"
pass "credential policy found"
