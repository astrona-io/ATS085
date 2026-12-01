# Peer A Cluster With A BGP Router And Advertise A Service — Solution

You solve this lab with three Cilium BGP objects. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get nodes -L bgp -o wide
kubectl -n starfleet-085-020-03-01 get service bridge
kubectl -n bgp-085-020-03-01 exec frr -- vtysh -c 'show bgp summary'
```

The first command shows which node has `bgp=enabled` and the `INTERNAL-IP` of each node. Note the address of the node that ends in `-worker2`: the router listens there. The router lists one neighbour, the `-worker` node, and the session is not established, because Cilium does not speak BGP yet.

## Step 2: describe the session settings (check `peer-config`)

A `CiliumBGPPeerConfig` holds the settings of a session: timers and the address families. The `advertisements` selector inside a family decides which `CiliumBGPAdvertisement` objects are sent over sessions that use this config.

Save this as `peer-config.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumBGPPeerConfig
metadata:
  name: router
spec:
  timers:
    holdTimeSeconds: 9
    keepAliveTimeSeconds: 3
  families:
  - afi: ipv4
    safi: unicast
    advertisements:
      matchLabels:
        advertise: bgp
```

Apply it:

```sh
kubectl apply -f peer-config.yaml
```

## Step 3: start the BGP instance on the node (check `cluster-config`)

A `CiliumBGPClusterConfig` picks the nodes that run BGP with `nodeSelector`, gives them a local autonomous system number (ASN) and lists the peers. Read the router's address from the node:

```sh
ROUTER_NODE=$(kubectl get nodes -o name | grep -- '-worker2$' | cut -d/ -f2)
kubectl get node "$ROUTER_NODE" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

Save this as `cluster-config.yaml` and replace `ROUTER_ADDRESS` with the address the last command printed:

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
      peerAddress: ROUTER_ADDRESS
      peerConfigRef:
        name: router
```

Apply it:

```sh
kubectl apply -f cluster-config.yaml
```

## Step 4: advertise the Service address (check `advertisement`)

A `CiliumBGPAdvertisement` says what to announce. The type `Service` with the address type `LoadBalancerIP` announces the external addresses of the Services its `selector` matches. Its label `advertise: bgp` is what the peer config selects.

Save this as `advertisement.yaml`:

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
      matchLabels:
        pool: starfleet
```

Apply it:

```sh
kubectl apply -f advertisement.yaml
```

## Step 5: read the session on the router (check `session-established`)

```sh
kubectl -n bgp-085-020-03-01 exec frr -- vtysh -c 'show bgp summary'
```

The neighbour row for the `-worker` node now shows a number of received prefixes instead of a state such as `Active` or `Connect`. A session that stays in `Active` usually has a wrong peer address or ASN.

## Step 6: find the route (check `route-learned`)

```sh
ADDRESS=$(kubectl -n starfleet-085-020-03-01 get service bridge -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n bgp-085-020-03-01 exec frr -- vtysh -c 'show bgp ipv4 unicast' | grep "$ADDRESS/32"
```

The second command prints a line for `$ADDRESS/32` with the `-worker` node's address as the next hop.

## Step 7: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> The local ASN is the cluster's (65001) and the peer ASN is the router's (65000). Swapping them keeps the session in `Active`.
>
> The peer address is the InternalIP of the `-worker2` node, not the address of the `frr` pod name or of the `-worker` node.
>
> An advertisement without the label `advertise: bgp` is never sent, because the peer config selects advertisements by that label.
>
> An advertisement without a `selector` announces no Service. Select `bridge` by its label.
