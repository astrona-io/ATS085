#!/usr/bin/env bash
# Removes kube-proxy, installs Cilium 1.21.0-pre.4 with Helm and creates the starting state.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-020-01-02}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
cluster="${ASTRONA_KIND_CLUSTER:-astro-ats-085-lab-020-01-02}"
bootstrap_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl -n kube-system delete daemonset kube-proxy --ignore-not-found
kubectl -n kube-system delete configmap kube-proxy --ignore-not-found
# The Gateway API definitions must exist before Cilium starts.
# Downloads a release manifest with retries (GitHub answers with a 5xx now and then), then applies it.
apply_url() {
  local file
  file="$(mktemp)"
  curl --fail --silent --show-error --location --retry 5 --retry-all-errors --max-time 120 "$1" -o "$file"
  kubectl apply --server-side -f "$file"
  rm -f "$file"
}
apply_url https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.6.3/experimental-install.yaml
chart_path="$(mktemp)"
trap 'rm -f "$chart_path"' EXIT
curl --fail --silent --show-error --location --max-time 120 https://helm.cilium.io/cilium-1.21.0-pre.4.tgz -o "$chart_path"
echo "c913f29730b65d916433a19eed24c557db2c6fa75d4039e03895f0aa09f51bb2  $chart_path" | shasum -a 256 -c -
helm upgrade --install cilium "$chart_path" --namespace kube-system --values "$bootstrap_directory/values.yaml" --set k8sServiceHost="$cluster-control-plane" --wait --timeout 300s
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-relay --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-ui --timeout=300s
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl apply -f "$bootstrap_directory/manifests/start.yaml"
kubectl -n starfleet-085-020-01-02 rollout status deployment/scout-v1 --timeout=180s
kubectl -n outpost-085-020-01-02 rollout status deployment/probe --timeout=180s
kubectl -n starfleet-085-020-01-02 wait --for=condition=Ready pod/shuttle --timeout=120s
kubectl -n starfleet-085-020-01-02 wait --for=condition=Programmed gateway/starfleet-gateway --timeout=180s
# outpost-gateway has no pool that serves it yet, so it stays without an address.
