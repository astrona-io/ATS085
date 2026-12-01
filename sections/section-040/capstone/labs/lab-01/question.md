# Design The Traffic Between Two Clusters

Clusters `west` (your current context, `kind-astro-ats-085-lab-040-cap-01`) and `east` (context `kind-astro-ats-085-lab-040-cap-01-east`) are connected with Cilium Cluster Mesh. Both run the Services `probe`, `scout` and `bridge` in namespace `starfleet-085-040-cap-01`, and the pod `shuttle` calls them. No Service is global yet.

1. `probe` is global in both clusters with the default balancing over all backends.
2. `scout` is global in both clusters. Clients in `west` use `west` backends and fail over to `east` when `west` has none; clients in `east` keep the default balancing.
3. `bridge` is global in both clusters. `west` does not offer its backends to `east`, but clients in `west` use the backends of both clusters.
4. From `shuttle` in `west`: `http://probe` and `http://bridge` are answered by both clusters, `http://scout` only by `scout from west`.
5. From `shuttle` in `east`: `http://probe` and `http://scout` are answered by both clusters, `http://bridge` only by `bridge from east`.

Change only Service annotations. Do not change the Deployments or the pods.
