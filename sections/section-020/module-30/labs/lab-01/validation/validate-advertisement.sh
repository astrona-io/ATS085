#!/usr/bin/env bash
# A CiliumBGPAdvertisement with the label advertise=bgp announces LoadBalancer addresses of Services
set -uo pipefail
fail() { echo "FAIL: $*"; exit 1; }
pass() { echo "PASS: $*"; exit 0; }
found=""
for name in $(kubectl get ciliumbgpadvertisement -l advertise=bgp -o name 2>/dev/null); do
  d="$(kubectl get "$name" -o jsonpath="{.spec.advertisements[*].advertisementType}|{.spec.advertisements[*].service.addresses[*]}" 2>/dev/null)"
  case "$d" in *Service*"|"*LoadBalancerIP*) found="$d" ;; esac
done
[ -n "$found" ] || fail "no advertisement of type Service with LoadBalancerIP and the label advertise=bgp"
pass "advertisement found"
