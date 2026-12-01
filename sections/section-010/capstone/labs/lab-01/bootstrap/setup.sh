#!/usr/bin/env bash
# Installs Gateway API Inference Extension CRDs, Envoy Gateway and Agent Router,
# then creates the starting state. Versions: GAIE CRDs v1.6.2, llm-d-router CRDs v1.0.0, Agent Router v1.3.0, Envoy Gateway v1.10.0.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-010-cap-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
bootstrap_directory="$(cd "$(dirname "$0")" && pwd)"
# Downloads a release manifest with retries (GitHub answers with a 5xx now and then), then applies it.
apply_url() {
  local file
  file="$(mktemp)"
  curl --fail --silent --show-error --location --retry 5 --retry-all-errors --max-time 120 "$1" -o "$file"
  kubectl apply --server-side -f "$file"
  rm -f "$file"
}
apply_url https://github.com/kubernetes-sigs/gateway-api-inference-extension/releases/download/v1.6.2/manifests.yaml
# InferenceObjective and InferenceModelRewrite moved from the extension to llm-d in v1.6.0.
apply_url https://github.com/llm-d/llm-d-router/releases/download/v1.0.0/manifests.yaml
# Envoy Gateway first: it brings the Gateway API CRDs, which the Agent Router controller indexes on start.
helm upgrade --install eg oci://docker.io/envoyproxy/gateway-helm --version v1.10.0 --namespace envoy-gateway-system --create-namespace \
  -f "$bootstrap_directory/eg-values.yaml" -f "$bootstrap_directory/eg-addon.yaml"
helm upgrade --install aieg-crd oci://docker.io/envoyproxy/ai-gateway-crds-helm --version v1.3.0 --namespace envoy-ai-gateway-system --create-namespace
helm upgrade --install aieg oci://docker.io/envoyproxy/ai-gateway-helm --version v1.3.0 --namespace envoy-ai-gateway-system --create-namespace
# The InferencePool ClusterRole for the envoy-gateway service account ships in the Agent Router chart,
# so Envoy Gateway only becomes ready after that chart is installed.
kubectl wait --timeout=3m -n envoy-gateway-system deployment/envoy-gateway --for=condition=Available
kubectl wait --timeout=3m -n envoy-ai-gateway-system deployment/ai-gateway-controller --for=condition=Available
kubectl apply -f "$bootstrap_directory/manifests/"
kubectl -n starfleet-085-010-cap-01 rollout status deployment/model-small --timeout=180s
kubectl -n starfleet-085-010-cap-01 rollout status deployment/model-large --timeout=180s
kubectl -n starfleet-085-010-cap-01 rollout status deployment/llama-pool --timeout=180s
kubectl -n starfleet-085-010-cap-01 rollout status deployment/llama-pool-epp --timeout=180s
kubectl -n starfleet-085-010-cap-01 wait --for=condition=Ready pod/shuttle --timeout=120s
kubectl -n starfleet-085-010-cap-01 wait --for=condition=Programmed gateway/starfleet-gateway --timeout=180s
