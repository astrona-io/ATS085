# Prefer Local Backends And Stop Offering One Service

Clusters `west` (your current context, `kind-astro-ats-085-lab-040-02-01`) and `east` (context `kind-astro-ats-085-lab-040-02-01-east`) share the global Services `probe`, `bridge` and `scout` in namespace `starfleet-085-040-02-01`. Every client is answered by both clusters today. Change only the Services in `west`.

1. `scout` must prefer local backends: `shuttle` in `west` is answered only by `scout from west`, and the Service still fails over to `east` when `west` has no backend.
2. `bridge` in `west` must stop offering its backends to other clusters: `shuttle` in `east` is answered only by `bridge from east`.
3. `shuttle` in `west` must still be answered by `bridge` in both clusters.
4. Every Service stays global, and `probe` and all Services in `east` keep the default behaviour.

Change only Service annotations. Do not change the Deployments or the pods.
