#!/usr/bin/env bash
# Both Services have the sharing key bridge-front
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
svc_ip() { kubectl -n starfleet get svc "$1" -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null; }
for name in bridge bridge-metrics; do
  key="$(kubectl -n starfleet get svc "$name" -o jsonpath='{.metadata.annotations.lbipam\.cilium\.io/sharing-key}' 2>/dev/null)"
  [ "$key" = "bridge-front" ] || fail "$name has sharing key '$key'"
done
pass "sharing keys found"
