#!/usr/bin/env bash
# Removes kube-proxy, installs Cilium 1.20.4 with Helm and creates the starting state.
# UNTESTED: static checks only.
set -euo pipefail
if [[ "$(kubectl config current-context)" != "kind-astro-ats-085-lab-020-01-02" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
bootstrap_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl -n kube-system delete daemonset kube-proxy --ignore-not-found
kubectl -n kube-system delete configmap kube-proxy --ignore-not-found
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.6.3/experimental-install.yaml
chart_path="$(mktemp)"
trap 'rm -f "$chart_path"' EXIT
curl --fail --silent --show-error --location --max-time 120 https://helm.cilium.io/cilium-1.20.4.tgz -o "$chart_path"
echo "505abff8385811df1a949776fc42e9f10697989a332acc86d6e8933efcb855ed  $chart_path" | shasum -a 256 -c -
helm upgrade --install cilium "$chart_path" --namespace kube-system --values "$bootstrap_directory/values.yaml" --wait --timeout 300s
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=300s
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl apply -f "$bootstrap_directory/manifests/"
kubectl -n starfleet rollout status deployment/scout-v1 --timeout=180s
kubectl -n starfleet rollout status deployment/scout-v2 --timeout=180s
kubectl -n starfleet wait --for=condition=Ready pod/shuttle --timeout=120s
kubectl -n starfleet wait --for=condition=Programmed gateway/starfleet-gateway --timeout=180s
certificate_directory="$(mktemp -d)"
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=scout.starfleet.test" -addext "subjectAltName=DNS:scout.starfleet.test" -keyout "$certificate_directory/tls.key" -out "$certificate_directory/tls.crt" >/dev/null 2>&1
kubectl -n starfleet create secret tls scout-tls --cert="$certificate_directory/tls.crt" --key="$certificate_directory/tls.key" --dry-run=client -o yaml | kubectl apply -f -
