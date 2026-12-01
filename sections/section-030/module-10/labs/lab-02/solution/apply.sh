#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-085-lab-030-01-02}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
cd "$(mktemp -d)"
NODE_NETWORK=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}' | sed 's|\.[0-9]*\.[0-9]*$|.0.0/16|')
cat > egress-policies.yaml <<EOF
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: shuttle-wide
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet-085-030-01-02
  destinationCIDRs:
  - 0.0.0.0/0
  excludedCIDRs:
  - 10.244.0.0/16
  - 10.96.0.0/12
  - $NODE_NETWORK
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
---
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: decoy-partner
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: decoy
        io.kubernetes.pod.namespace: starfleet-085-030-01-02
  destinationCIDRs:
  - 198.51.100.0/24
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
EOF
kubectl apply -f egress-policies.yaml
