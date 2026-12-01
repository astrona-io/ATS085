# Make A Service Global In Two Clusters

Clusters `west` (your current context, `kind-astro-ats-085-lab-040-01-01`) and `east` (context `kind-astro-ats-085-lab-040-01-01-east`) are connected with Cilium Cluster Mesh. Both run the Services `probe` and `bridge` in namespace `starfleet-085-040-01-01`, and the pod `shuttle` calls them. Each backend answers with its cluster name, for example `probe from west`.

1. Make the Service `probe` global in both clusters.
2. From `shuttle` in `west`, `http://probe` must be answered by `probe from west` and `probe from east`.
3. From `shuttle` in `east`, `http://probe` must be answered by both clusters too.
4. `bridge` must stay local: `shuttle` in each cluster is answered only by its own cluster.

Change only Service annotations. Do not change the Deployments or the pods.
