# BGP Routing With The Cilium BGP Control Plane (Playground)

- **Slug:** ats-085-playground-020-03
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Three-node kind cluster with Cilium 1.21.0-pre.4 (BGP control plane on), the pool `starfleet-pool`, the LoadBalancer Service `bridge` and an FRRouting router (ASN 65000) in the Pod `bgp/frr` on the node `...-worker2`. The node `...-worker` carries the label `bgp=enabled`. No Cilium BGP objects exist.

## Run it

```sh
astrona run -c sections/section-020/module-30/playground
astrona destroy ats-085-playground-020-03
```
