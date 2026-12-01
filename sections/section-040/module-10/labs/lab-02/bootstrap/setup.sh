#!/usr/bin/env bash
# Two kind clusters: "west" (this environment) and "east" (the linked cluster).
# Both run Cilium 1.21.0-pre.4 with one shared certificate authority and are connected with Cluster Mesh.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-040-01-02}"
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
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CILIUM_VERSION="v1.21.0-pre.4"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
curl --fail --silent --show-error --location --max-time 120 https://helm.cilium.io/cilium-1.21.0-pre.4.tgz -o "$work_dir/cilium.tgz"
echo "c913f29730b65d916433a19eed24c557db2c6fa75d4039e03895f0aa09f51bb2  $work_dir/cilium.tgz" | shasum -a 256 -c -
tar -xzf "$work_dir/cilium.tgz" -C "$work_dir"
# The cilium CLI v0.20.3 runs Cluster Mesh below. It is downloaded and checked here, so the setup does not depend on a CLI on the host.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) cli_platform=linux-amd64 cli_sha256=b987ad0d195310d3fc96553aa7bcd41d1e97b64713ecdfee3eb48dd27e1ec7d7 ;;
  Linux-aarch64 | Linux-arm64) cli_platform=linux-arm64 cli_sha256=fa1bd66b407ec205e88746fc0b17590a247f255bf71bb9dfb0008b14d158f68d ;;
  Darwin-x86_64) cli_platform=darwin-amd64 cli_sha256=6141f85d8ddb9c2b26fb0ab7eb2ed7a5d0e9efe1fe59006419f30d8c2434b60c ;;
  Darwin-arm64) cli_platform=darwin-arm64 cli_sha256=5a53acbe09f1515f52b7e625517872dd0d0e02e2f6082c919527cc507b110a15 ;;
  *) printf 'No cilium CLI build for %s\n' "$(uname -sm)" >&2; exit 1 ;;
esac
curl --fail --silent --show-error --location --retry 5 --retry-all-errors --max-time 120 \
  "https://github.com/cilium/cilium-cli/releases/download/v0.20.3/cilium-$cli_platform.tar.gz" -o "$work_dir/cilium-cli.tar.gz"
echo "$cli_sha256  $work_dir/cilium-cli.tar.gz" | shasum -a 256 -c -
mkdir -p "$work_dir/bin"
tar -xzf "$work_dir/cilium-cli.tar.gz" -C "$work_dir/bin" cilium
export PATH="$work_dir/bin:$PATH"
# One certificate authority for both clusters. Cluster Mesh needs every cluster to trust the certificates of the others.
# The CA must outlive the 365-day leaf certificates, or certgen (cilium clustermesh enable) refuses to sign them.
openssl req -x509 -newkey rsa:2048 -nodes -days 1095 -subj "/CN=Cilium CA" \
  -keyout "$work_dir/ca.key" -out "$work_dir/ca.crt" >/dev/null 2>&1
CA_CERT="$(base64 < "$work_dir/ca.crt" | tr -d '\n')"
CA_KEY="$(base64 < "$work_dir/ca.key" | tr -d '\n')"
install_cilium() {
  local context="$1" cluster_name="$2" cluster_id="$3"
  cilium install --context "$context" --version "$CILIUM_VERSION" --chart-directory "$work_dir/cilium" \
    --set hubble.relay.enabled=true --set hubble.ui.enabled=true \
    --set image.useDigest=false --set operator.image.useDigest=false --set envoy.image.useDigest=false \
    --set hubble.relay.image.useDigest=false --set hubble.ui.frontend.image.useDigest=false \
    --set hubble.ui.backend.image.useDigest=false --set clustermesh.apiserver.image.useDigest=false \
    --set cluster.name="$cluster_name" --set cluster.id="$cluster_id" \
    --set ipam.mode=kubernetes --set operator.replicas=1 \
    --set tls.ca.cert="$CA_CERT" --set tls.ca.key="$CA_KEY" \
    --wait --wait-duration 8m
  kubectl --context "$context" -n kube-system rollout status deployment/hubble-relay --timeout=300s
  kubectl --context "$context" -n kube-system rollout status deployment/hubble-ui --timeout=300s
}
install_cilium "$WEST_CONTEXT" west 1
install_cilium "$EAST_CONTEXT" east 2
cilium clustermesh enable --context "$WEST_CONTEXT" --service-type NodePort
cilium clustermesh enable --context "$EAST_CONTEXT" --service-type NodePort
cilium clustermesh status --context "$WEST_CONTEXT" --wait
cilium clustermesh status --context "$EAST_CONTEXT" --wait
cilium clustermesh connect --context "$WEST_CONTEXT" --destination-context "$EAST_CONTEXT"
cilium clustermesh status --context "$WEST_CONTEXT" --wait
cilium clustermesh status --context "$EAST_CONTEXT" --wait
kubectl --context "$WEST_CONTEXT" apply -f "$DIR/bootstrap/manifests/west.yaml"
kubectl --context "$EAST_CONTEXT" apply -f "$DIR/bootstrap/manifests/east.yaml"
for target in "$WEST_CONTEXT" "$EAST_CONTEXT"; do
  for name in probe bridge scout; do
    kubectl --context "$target" -n starfleet-085-040-01-02 rollout status "deployment/$name" --timeout=240s
  done
  kubectl --context "$target" -n starfleet-085-040-01-02 wait --for=condition=Ready pod/shuttle --timeout=240s
done
kubectl --context "$WEST_CONTEXT" -n starfleet-085-040-01-02 annotate svc probe service.cilium.io/global=true --overwrite
kubectl --context "$EAST_CONTEXT" -n starfleet-085-040-01-02 annotate svc probe service.cilium.io/global=true --overwrite
echo "[env] Ready."
