#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`; solution.md gives the same steps.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-040-01-02}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
EAST_CONTEXT="${ASTRONA_CLUSTER_EAST_CONTEXT:?ASTRONA_CLUSTER_EAST_CONTEXT is not set}"
if ! kubectl config get-contexts -o name | grep -qx "$EAST_CONTEXT"; then
  export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}:${ASTRONA_CLUSTER_EAST_KUBECONFIG:?ASTRONA_CLUSTER_EAST_KUBECONFIG is not set}"
fi
WEST_CONTEXT="$context"
NS=starfleet-085-040-01-02
solution_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl --context "$WEST_CONTEXT" apply -f "$solution_directory/ciliumnetworkpolicy-probe-from-west.yaml"
kubectl --context "$EAST_CONTEXT" apply -f "$solution_directory/ciliumnetworkpolicy-probe-from-west.yaml"
