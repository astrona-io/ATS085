#!/usr/bin/env bash
# Reference solution. Run only by `astrona test`.
set -euo pipefail
router_node="$(kubectl get nodes -o name | sed 's|node/||' | grep -- '-worker2$')"
router_address="$(kubectl get node "$router_node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')"
kubectl apply -f - <<PEER
apiVersion: cilium.io/v2
kind: CiliumBGPPeerConfig
metadata:
  name: router
spec:
  timers:
    holdTimeSeconds: 9
    keepAliveTimeSeconds: 3
  gracefulRestart:
    enabled: true
    restartTimeSeconds: 15
  families:
  - afi: ipv4
    safi: unicast
    advertisements:
      matchLabels:
        advertise: bgp
---
apiVersion: cilium.io/v2
kind: CiliumBGPClusterConfig
metadata:
  name: starfleet-bgp
spec:
  nodeSelector:
    matchLabels:
      bgp: enabled
  bgpInstances:
  - name: instance-65001
    localASN: 65001
    peers:
    - name: router
      peerASN: 65000
      peerAddress: $router_address
      peerConfigRef:
        name: router
---
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata:
  name: services
  labels:
    advertise: bgp
spec:
  advertisements:
  - advertisementType: Service
    service:
      addresses:
      - LoadBalancerIP
    selector:
      matchExpressions:
      - key: somekey
        operator: NotIn
        values:
        - never-used-value
PEER
sleep 30
