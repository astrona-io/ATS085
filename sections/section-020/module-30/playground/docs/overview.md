# Overview: BGP Routing With The Cilium BGP Control Plane (Playground)

This is a playground, not a lab. It starts a fresh three-node kind cluster (Kubernetes v1.37.0) with Cilium 1.21.0-pre.4 and the BGP control plane on. There is no task, no `astrona submit` and no pass or fail.

The **Hubble UI** tab shows the service map and the flows of the cluster.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-020-03)"
```

## What is in the cluster

| Namespace | Object | What it is |
| --- | --- | --- |
| `bgp` | Pod `frr` | An FRRouting router with ASN 65000 in the host network of the node `...-worker2` |
| `bgp` | ConfigMap `frr-config` | The router configuration; it expects a neighbour with ASN 65001 at the address of the node `...-worker` |
| `starfleet` | Deployment and Service `bridge` | A `LoadBalancer` Service with the label `pool: starfleet` and an address from the pool |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |
| cluster | `CiliumLoadBalancerIPPool` `starfleet-pool` | Addresses 192.168.250.200 to 192.168.250.220 |

The node `...-worker` has the label `bgp=enabled`. No `CiliumBGP*` object exists yet.

## Practice tasks

- Write the peer configuration `router` and the cluster configuration `starfleet-bgp`, and bring the session to the state `Established`.
- Write an advertisement for LoadBalancer addresses and find the `/32` route for the `bridge` address on the router.
- Add an advertisement for the Pod network with a community and find the community on the router.
- Change the peer ASN to a wrong value, read the log of the router, and restore it.
