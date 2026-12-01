# Select Services And Share An Address

In namespace `starfleet-085-020-02-02`, the `LoadBalancer` Services `bridge` (port 80) and `bridge-metrics` (port 9090) have the label `pool: starfleet` and no address. The team has few addresses, so both Services must use one.

1. Give both Services the annotation `lbipam.cilium.io/sharing-key` with the value `bridge-front`.
2. Create a `CiliumLoadBalancerIPPool` named `starfleet-pool` with one block from `192.168.250.200` to `192.168.250.220` that serves only Services labelled `pool: starfleet`.
3. `bridge` and `bridge-metrics` get the same external address from that block.
4. Pod `shuttle` receives `bridge` from that address on port 80 and on port 9090.

Do not change the ports, the selectors, the labels or the Deployment.
