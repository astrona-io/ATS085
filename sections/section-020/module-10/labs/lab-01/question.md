# Give A Gateway A Fixed Address

The Gateway `starfleet-gateway` in namespace `starfleet-085-020-01-01` must move to the fixed address `192.168.250.210`, requested the way the Gateway API defines it.

1. Create a `CiliumLoadBalancerIPPool` named `gateway-fixed` that holds only `192.168.250.210`.
2. Make `starfleet-gateway` ask for `192.168.250.210` in `spec.addresses` (type `IPAddress`), and remove the annotation `io.cilium/lb-ipam-ips` that pins it to its old address.
3. `starfleet-gateway` is `Programmed`, reports `192.168.250.210` in `status.addresses`, and its `LoadBalancer` Service has that address.
4. A request from pod `shuttle` to `http://192.168.250.210/` returns `scout v1`.

Do not change `starfleet-pool`, `scout-route` or the Service that Cilium generates for the gateway.
