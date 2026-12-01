# Publish A Gateway On A Local Address

In namespace `starfleet-085-020-cap-01`, the Gateway `starfleet-gateway` (class `cilium`) has no address. Make it reachable on the local network and route requests to the Services `scout-v1` and `scout-v2` (port 80).

1. Create a `CiliumLoadBalancerIPPool` named `starfleet-pool`, with one block from `192.168.250.200` to `192.168.250.220`, that serves every Service.
2. The Gateway gets an address from that block.
3. Create a `CiliumL2AnnouncementPolicy` named `starfleet-l2` that announces the load balancer addresses of every Service on interfaces matching `^eth[0-9]+`.
4. A node holds the announcement lease for the Gateway's Service in `kube-system`.
5. Create an HTTPRoute named `scout-route` that attaches to `starfleet-gateway`; the Gateway accepts it and its backends resolve.
6. A request from `shuttle` to the Gateway address for `/` is answered by `scout v1`.
7. A request for the path prefix `/v2` is answered by `scout v2`.

Do not change the Gateway, the Services or the Deployments.
