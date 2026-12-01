#!/usr/bin/env bash
# Removes kube-proxy, installs Cilium 1.21.0-pre.4 with the BGP control plane, starts an FRRouting router and creates a Service with an address.
# Checked by reading, not tested.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-020-03-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
cluster="${ASTRONA_KIND_CLUSTER:-astro-ats-085-lab-020-03-01}"
namespace=starfleet-085-020-03-01
router_namespace=bgp-085-020-03-01
bootstrap_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl -n kube-system delete daemonset kube-proxy --ignore-not-found
kubectl -n kube-system delete configmap kube-proxy --ignore-not-found
chart_path="$(mktemp)"
frr_directory="$(mktemp -d)"
trap 'rm -f "$chart_path" "$frr_directory"/*; rmdir "$frr_directory"' EXIT
curl --fail --silent --show-error --location --max-time 120 https://helm.cilium.io/cilium-1.21.0-pre.4.tgz -o "$chart_path"
echo "c913f29730b65d916433a19eed24c557db2c6fa75d4039e03895f0aa09f51bb2  $chart_path" | shasum -a 256 -c -
# Without kube-proxy, Cilium reaches the API server through the control plane node by name.
helm upgrade --install cilium "$chart_path" --namespace kube-system --values "$bootstrap_directory/values.yaml" \
  --set k8sServiceHost="$cluster-control-plane" --wait --timeout 300s
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-relay --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-ui --timeout=300s
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl apply -f "$bootstrap_directory/manifests/"
kubectl -n "$namespace" rollout status deployment/bridge --timeout=180s
kubectl -n "$namespace" wait --for=condition=Ready pod/shuttle --timeout=120s

# The node <cluster>-worker speaks BGP. The router runs in the host network of <cluster>-worker2.
speaker_node="$cluster-worker"
router_node="$cluster-worker2"
kubectl label node "$speaker_node" bgp=enabled --overwrite
kubectl label node "$router_node" bgp-router=frr --overwrite
speaker_address="$(kubectl get node "$speaker_node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')"
router_address="$(kubectl get node "$router_node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')"

kubectl create namespace "$router_namespace" --dry-run=client -o yaml | kubectl apply -f -
printf 'bgpd=yes\nzebra=yes\nvtysh_enable=yes\nzebra_options="  -A 127.0.0.1 -s 90000000"\nbgpd_options="   -A 127.0.0.1"\n' > "$frr_directory/daemons"
printf 'service integrated-vtysh-config\n' > "$frr_directory/vtysh.conf"
cat > "$frr_directory/frr.conf" <<FRRCONF
frr defaults traditional
hostname router
log stdout informational
!
router bgp 65000
 bgp router-id $router_address
 no bgp ebgp-requires-policy
 neighbor $speaker_address remote-as 65001
 !
 address-family ipv4 unicast
  neighbor $speaker_address activate
 exit-address-family
!
FRRCONF
kubectl -n "$router_namespace" create configmap frr-config --from-file="$frr_directory/daemons" --from-file="$frr_directory/vtysh.conf" --from-file="$frr_directory/frr.conf" --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f "$bootstrap_directory/router/frr.yaml"
kubectl -n "$router_namespace" wait --for=condition=Ready pod/frr --timeout=180s
