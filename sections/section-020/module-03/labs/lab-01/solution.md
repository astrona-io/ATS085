---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Peer A Cluster With A BGP Router And Advertise A Service: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-03-01)"
```

## Step 1: Read the start state

```sh
kubectl get nodes -L bgp
kubectl -n starfleet get svc bridge
kubectl -n bgp exec frr -- vtysh -c 'show bgp summary'
```

Only the node `...-worker` has the label. The Service has an address. The router lists the node as a neighbour in the state `Active`, because the agent does not speak BGP yet.

## Step 2: Write the peer configuration

Save this as `bgppeerconfig-router.yaml`:

```yaml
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
```

Apply it:

```sh
kubectl apply -f bgppeerconfig-router.yaml
```

## Step 3: Write the cluster configuration

Read the address of the node `...-worker2`:

```sh
kubectl get node -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}'
```

Save this as `bgpclusterconfig-starfleet.yaml` and replace `<ROUTER_ADDRESS>` with that address:

```yaml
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
      peerAddress: <ROUTER_ADDRESS>
      peerConfigRef:
        name: router
```

Apply it:

```sh
kubectl apply -f bgpclusterconfig-starfleet.yaml
```

## Step 4: Write the advertisement

Save this as `bgpadvertisement-services.yaml`:

```yaml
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
```

Apply it:

```sh
kubectl apply -f bgpadvertisement-services.yaml
```

## Step 5: Check

```sh
cilium bgp peers
kubectl -n bgp exec frr -- vtysh -c 'show bgp summary'
kubectl -n bgp exec frr -- vtysh -c 'show bgp ipv4 unicast'
```

The session is `established`, and the router lists the address of `bridge` with a `/32` prefix. The session needs some seconds to start.

Submit with `astrona submit -c sections/section-020/module-03/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-020-03-01`.

## Common pitfalls

> [!WARNING]
> A peer address that is not the address of the router, or a wrong `peerASN`, keeps the session out of `Established`. An advertisement without the label `advertise: bgp` is not selected by the peer configuration. An advertisement of the type `Service` without a selector announces nothing.
