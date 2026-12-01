#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`; solution.md gives the same steps.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-040-02-02}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
# The linked cluster "east" always has the context <this context>-east.
EAST_CONTEXT="${ASTRONA_CLUSTER_EAST_CONTEXT:-${context}-east}"
if [[ "$EAST_CONTEXT" != "${context}-east" ]]; then
  printf 'Refusing to operate on another east context\n' >&2
  exit 1
fi
if ! kubectl config get-contexts -o name | grep -qx "$EAST_CONTEXT"; then
  export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}:${ASTRONA_CLUSTER_EAST_KUBECONFIG:?ASTRONA_CLUSTER_EAST_KUBECONFIG is not set}"
fi
WEST_CONTEXT="$context"
NS=starfleet-085-040-02-02
kubectl --context "$EAST_CONTEXT" -n "$NS" annotate service scout service.cilium.io/global=true --overwrite
kubectl --context "$EAST_CONTEXT" -n "$NS" annotate service bridge service.cilium.io/globl- service.cilium.io/global=true --overwrite
