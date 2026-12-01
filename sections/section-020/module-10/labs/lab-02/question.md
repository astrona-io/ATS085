# Give A Second Team Its Own Address Pool

The Gateway `outpost-gateway` in namespace `outpost-085-020-01-02` has no address, because the only pool serves the namespace `starfleet-085-020-01-02`. Give the outpost team its own pool.

1. Create a `CiliumLoadBalancerIPPool` named `outpost-pool` with the addresses `192.168.250.230` to `192.168.250.235` that serves only Services in `outpost-085-020-01-02`.
2. `outpost-gateway` is `Programmed` with an address from `outpost-pool`.
3. A request from pod `shuttle` (namespace `starfleet-085-020-01-02`) to the address of `outpost-gateway` returns `probe outpost`.
4. `starfleet-gateway` keeps an address from `starfleet-pool`, and `shuttle` still gets `scout v1` from it.

Do not change `starfleet-pool`, the gateways or the routes.
