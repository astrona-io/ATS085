# Allow Only One Cluster With A Network Policy

Clusters `west` (your current context, `kind-astro-ats-085-lab-040-01-02`) and `east` (context `kind-astro-ats-085-lab-040-01-02-east`) share the global Service `probe` in namespace `starfleet-085-040-01-02`, and the pod `shuttle` (label `app=shuttle`) runs in both. Only clients of `west` may call `probe`, in either cluster.

1. In `west`, create a `CiliumNetworkPolicy` named `probe-from-west` that selects the pods labelled `app=probe` and allows ingress only from pods labelled `app=shuttle` in the cluster `west`.
2. Create the same policy in `east`.
3. `shuttle` in `west` must still be answered by `probe` in both clusters.
4. `shuttle` in `east` must get no answer from `probe`.

Do not change the Deployments, the pods or the Service annotations.
