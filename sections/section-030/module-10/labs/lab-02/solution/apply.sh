#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
node_network="$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}' | sed 's|\.[0-9]*$|.0/16|')"
kubectl apply -f - <<POLICIES
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: shuttle-wide
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - 0.0.0.0/0
  excludedCIDRs:
  - 10.244.0.0/16
  - 10.96.0.0/12
  - $node_network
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
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - 198.51.100.0/24
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
POLICIES
sleep 15
