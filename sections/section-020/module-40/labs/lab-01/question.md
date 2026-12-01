# Route Requests With An Ingress

In namespace `starfleet-085-020-04-01`, the Services `scout-v1` and `scout-v2` (port 80) answer `scout v1` and `scout v2`. Publish them through one Ingress named `scout`, served by Cilium.

1. The Ingress `scout` uses the IngressClass `cilium` and has an address.
2. It has a rule for the host `scout.starfleet.test` in which the path prefix `/v2` goes to `scout-v2` on port 80.
3. A request from `shuttle` to the Ingress address for `/v2` with the host `scout.starfleet.test` is answered by `scout v2`.
4. The same host with the path prefix `/v1` is answered by `scout v1`.
5. Every other request goes to `scout-v1` on port 80 through the default backend.

Do not change the Services, the Deployments or the pool.
