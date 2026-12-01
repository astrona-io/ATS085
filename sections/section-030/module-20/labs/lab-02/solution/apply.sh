#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
client_node="$(kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$')"
gateway_node="$(kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker$')"
kubectl label node "$client_node" egress-node=true --overwrite
sleep 10
kubectl label node "$gateway_node" egress-node-
sleep 15
