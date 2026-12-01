# Find Why Global Services Do Not Merge

Clusters `west` (your current context, `kind-astro-ats-085-lab-040-02-02`) and `east` (context `kind-astro-ats-085-lab-040-02-02-east`) are connected, and the mesh is healthy. The Services `probe`, `scout` and `bridge` in namespace `starfleet-085-040-02-02` should all be global, but `scout` from `west` and `bridge` from `east` each reach only one cluster.

1. Fix `scout` so that it is global in both clusters.
2. Fix `bridge` so that it is global in both clusters, with no wrong annotation left behind.
3. `shuttle` in `west` must be answered by `scout` in both clusters, and `probe` must stay global.
4. `shuttle` in `east` must be answered by `bridge` in both clusters.

Change only Service annotations. Do not change the Deployments or the pods.
