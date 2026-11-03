---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Cluster And Peer Configuration

Cilium splits the description of a BGP session into small objects. One object says which nodes speak BGP and with which neighbours. Another object holds the settings of a neighbour, such as timers. This split lets many neighbours share one set of settings. This part turns the control plane on and writes both objects.

## Turn the control plane on

The BGP control plane is off by default. The Helm value `bgpControlPlane.enabled=true` starts it in the Cilium agent. The playground already has the value set. Check the agent and the resource kinds.

<!-- astrona:playground:renew -->

```sh
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep -i BGPControlPlane
kubectl get crd | grep -i ciliumbgp
```

The setting must be `true`. The custom resource definitions (CRDs) list four kinds in the API group `cilium.io`: `CiliumBGPClusterConfig`, `CiliumBGPPeerConfig`, `CiliumBGPAdvertisement` and `CiliumBGPNodeConfigOverride`. The operator also creates a read-only `CiliumBGPNodeConfig` for each node that the cluster configuration selects, and it shows the state of the node.

## The four objects

- `CiliumBGPClusterConfig` selects nodes by label and lists BGP instances. An instance has a local ASN and a list of peers.
- `CiliumBGPPeerConfig` holds the settings that a peer uses: timers, graceful restart and the address families with the advertisements to send.
- `CiliumBGPAdvertisement` lists what to announce. The next part writes it.
- `CiliumBGPNodeConfigOverride` changes values for one node, such as the router ID or the local port.

## Write the peer configuration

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

The hold time is how long a side waits for a message before it declares the session dead. The keepalive time is how often a side sends a keepalive message. A common rule is a keepalive of one third of the hold time. Short timers detect failure fast and use more traffic. Graceful restart lets the router keep the routes for a short time while the agent restarts, so a restart of Cilium does not drop traffic.

The `families` list names the address family: `afi: ipv4` and `safi: unicast` mean IPv4 unicast routes. The `advertisements` selector picks the `CiliumBGPAdvertisement` objects that carry the label `advertise: bgp`.

## Write the cluster configuration

The peer needs the address of the router. In the playground, the router runs in the host network of the node `...-worker2`, so its address is the address of that node. Read it:

```sh
kubectl get node -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}'
```

Choose the address of the node whose name ends in `-worker2`. Save this as `bgpclusterconfig-starfleet.yaml` and replace `<ROUTER_ADDRESS>` with that address:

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

Read the fields. The `nodeSelector` makes only the node with `bgp=enabled` speak BGP. The instance sets the local ASN 65001. The peer has the ASN and the address of the router, and `peerConfigRef` points at the peer settings.

```mermaid
flowchart TB
    C["CiliumBGPClusterConfig"] -->|"nodeSelector bgp=enabled"| N["CiliumBGPNodeConfig"]
    C -->|"peerConfigRef"| P["CiliumBGPPeerConfig"]
    P -->|"advertisements selector"| A["CiliumBGPAdvertisement"]
```

The diagram shows that the cluster configuration points at the peer settings, and the peer settings select the advertisements.

## Check that the node configuration exists

After you apply the cluster configuration, the operator creates the node object:

```sh
kubectl get ciliumbgpnodeconfig
kubectl get ciliumbgpclusterconfig starfleet-bgp -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

There is one node configuration, for the labelled node. The cluster configuration conditions show whether a selector matched and whether the references are valid. A session still does not exist: the router also has to accept the neighbour.

## The router side

The router must have the same session description with the roles reversed: its local ASN is 65000, and it expects a neighbour with the ASN 65001 at the node address. The playground configured this when it started the router. Check it:

```sh
kubectl -n bgp exec frr -- vtysh -c 'show running-config'
```

Look for the `router bgp 65000` block and for the line with `remote-as 65001`. The next part makes the session announce something.

## What to remember

The agent needs `bgpControlPlane.enabled=true`. A `CiliumBGPClusterConfig` selects nodes and gives each BGP instance a local ASN and a list of peers. A `CiliumBGPPeerConfig` holds timers, graceful restart and the address families with the advertisement selector. The operator creates a `CiliumBGPNodeConfig` for each selected node. A session needs both sides to agree on addresses and ASNs. The open question is what the session carries, which is the job of the advertisement object.

## Common pitfalls

> [!WARNING]
> A `nodeSelector` that matches no node creates no node configuration and no session. A wrong `peerAddress` leaves the session in the connect or active state. A peer configuration whose advertisement label matches no advertisement establishes a session that announces nothing.
