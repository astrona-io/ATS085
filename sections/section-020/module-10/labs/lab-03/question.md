# Publish A Gateway And Route Requests By Path

In namespace `starfleet-085-020-01-03`, the Gateway `starfleet-gateway` (class `cilium`) has no address and no route. Give it an address from a Cilium pool and send its requests to the Services `scout-v1` and `scout-v2` (port 80).

1. Create a `CiliumLoadBalancerIPPool` named `starfleet-pool`, with one block from `192.168.250.200` to `192.168.250.220`, that serves every Service.
2. `starfleet-gateway` is `Programmed` and has an address from that block.
3. Create an `HTTPRoute` named `scout-route` that attaches to `starfleet-gateway`; it reports `Accepted` and `ResolvedRefs` as `True`.
4. A request from pod `shuttle` to the Gateway address for `/` is answered by `scout v1`.
5. A request for the path prefix `/v2` is answered by `scout v2`.

Do not change the Gateway, the Services or the Deployments.
