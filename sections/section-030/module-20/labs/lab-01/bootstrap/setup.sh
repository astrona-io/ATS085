#!/usr/bin/env bash
# Removes kube-proxy, installs Cilium 1.21.0-pre.4 with Helm and creates the starting state.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-030-02-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
cluster="${ASTRONA_KIND_CLUSTER:-astro-ats-085-lab-030-02-01}"
bootstrap_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl -n kube-system delete daemonset kube-proxy --ignore-not-found
kubectl -n kube-system delete configmap kube-proxy --ignore-not-found
chart_path="$(mktemp)"
trap 'rm -f "$chart_path"' EXIT
curl --fail --silent --show-error --location --max-time 120 https://helm.cilium.io/cilium-1.21.0-pre.4.tgz -o "$chart_path"
echo "c913f29730b65d916433a19eed24c557db2c6fa75d4039e03895f0aa09f51bb2  $chart_path" | shasum -a 256 -c -
helm upgrade --install cilium "$chart_path" --namespace kube-system --values "$bootstrap_directory/values.yaml" \
  --set k8sServiceHost="$cluster-control-plane" --wait --timeout 300s
kubectl -n kube-system rollout status daemonset/cilium --timeout=300s
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-relay --timeout=300s
kubectl -n kube-system rollout status deployment/hubble-ui --timeout=300s
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl label node "$cluster-worker" egress-node=true --overwrite
# The example Pods run on the second worker; the manifest names it through __CLUSTER__.
sed "s/__CLUSTER__/$cluster/g" "$bootstrap_directory/manifests/start.yaml" | kubectl apply -f -
kubectl -n starfleet-085-030-02-01 wait --for=condition=Ready pod/shuttle pod/decoy --timeout=120s
kubectl apply -f "$bootstrap_directory/policy.yaml"
# Wait until the agent on the second worker has programmed the wide policy for both Pods,
# so the starting state is the one the task describes (decoy still routed through the gateway).
agent="$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName="$cluster-worker2" -o jsonpath='{.items[0].metadata.name}')"
for pod in shuttle decoy; do
  address="$(kubectl -n starfleet-085-030-02-01 get pod "$pod" -o jsonpath='{.status.podIP}')"
  for attempt in $(seq 1 60); do
    table="$(kubectl -n kube-system exec "$agent" -c cilium-agent -- cilium-dbg bpf egress list || true)"
    if grep -qw -- "$address" <<<"$table"; then
      break
    fi
    if [[ "$attempt" -eq 60 ]]; then
      printf 'The egress table on %s has no row for %s after 120s\n' "$cluster-worker2" "$pod" >&2
      exit 1
    fi
    sleep 2
  done
done
