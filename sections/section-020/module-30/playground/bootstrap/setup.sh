#!/usr/bin/env bash
# Removes kube-proxy, installs Cilium 1.21.0-pre.4 with Helm, starts an FRRouting router and creates the starting state.
# UNTESTED: static checks only.
set -euo pipefail
if [[ "$(kubectl config current-context)" != "kind-astro-ats-085-playground-020-03" ]]; then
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
kubectl apply -f "$bootstrap_directory/manifests/"
kubectl -n starfleet rollout status deployment/bridge --timeout=180s
kubectl -n starfleet wait --for=condition=Ready pod/shuttle --timeout=120s

# The node ...-worker speaks BGP. The router runs on the node ...-worker2.
speaker_node="astro-ats-085-playground-020-03-worker"
router_node="astro-ats-085-playground-020-03-worker2"
kubectl label node "$speaker_node" bgp=enabled --overwrite
speaker_address="$(kubectl get node "$speaker_node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')"
router_address="$(kubectl get node "$router_node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')"

kubectl create namespace bgp --dry-run=client -o yaml | kubectl apply -f -
frr_directory="$(mktemp -d)"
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
kubectl -n bgp create configmap frr-config --from-file="$frr_directory/daemons" --from-file="$frr_directory/vtysh.conf" --from-file="$frr_directory/frr.conf" --dry-run=client -o yaml | kubectl apply -f -
rm -rf "$frr_directory"
kubectl apply -f "$bootstrap_directory/router/frr.yaml"
kubectl -n bgp wait --for=condition=Ready pod/frr --timeout=180s
echo "[env] Ready."
