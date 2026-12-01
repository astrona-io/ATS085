# Give A Service An Address And Announce It

In namespace `starfleet-085-020-02-01`, the `LoadBalancer` Service `bridge` (label `pool: starfleet`) has no external address. Give it one from a Cilium pool and make a node announce it on the local network.

1. Create a `CiliumLoadBalancerIPPool` named `starfleet-pool` with one block from `192.168.250.200` to `192.168.250.220` that serves only Services labelled `pool: starfleet`.
2. The Service `bridge` gets an external address from that block.
3. Create a `CiliumL2AnnouncementPolicy` named `starfleet-l2` that announces load balancer addresses of Services labelled `pool: starfleet` on interfaces matching `^eth[0-9]+`.
4. A node holds the announcement lease for `bridge` in `kube-system`.
5. Pod `shuttle` receives `bridge` from the Service's external address.

Do not change the Service, the Deployment or the pod `shuttle`.
