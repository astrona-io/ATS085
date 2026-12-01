#!/usr/bin/env bash
# Removes kube-proxy, installs Cilium 1.21.0-pre.4 with Helm and creates the starting state.
# UNTESTED: static checks only.
set -euo pipefail
if [[ "$(kubectl config current-context)" != "kind-astro-ats-085-playground-030-02" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
bootstrap_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl -n kube-system delete daemonset kube-proxy --ignore-not-found
kubectl -n kube-system delete configmap kube-proxy --ignore-not-found
chart_path="$(mktemp)"
trap 'rm -f "$chart_path"' EXIT
curl --fail --silent --show-error --location --max-time 120 https://helm.cilium.io/cilium-1.21.0-pre.4.tgz -o "$chart_path"
echo "c913f29730b65d916433a19eed24c557db2c6fa75d4039e03895f0aa09f51bb2  $chart_path" | shasum -a 256 -c -
helm upgrade --install cilium "$chart_path" --namespace kube-system --values "$bootstrap_directory/values.yaml" --wait --timeout 300s
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-relay --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-ui --timeout=300s
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl label node astro-ats-085-playground-030-02-worker egress-node=true --overwrite
kubectl apply -f "$bootstrap_directory/manifests/"
kubectl -n starfleet wait --for=condition=Ready pod/shuttle --timeout=120s
kubectl -n starfleet wait --for=condition=Ready pod/decoy --timeout=120s
kubectl apply -f "$bootstrap_directory/policy.yaml"
sleep 10
