# Export A Service With The MCS-API

Clusters `west` (your current context, `kind-astro-ats-085-lab-040-03-01`) and `east` (context `kind-astro-ats-085-lab-040-03-01-east`) are connected with Cilium Cluster Mesh and the Multi-Cluster Services API turned on. Both run the Services `probe` and `bridge` in namespace `starfleet-085-040-03-01`, and nothing is exported yet.

1. Export the Service `probe` from both clusters with a `ServiceExport`. Do not export `bridge`.
2. Both clusters must have a `ServiceImport` named `probe`.
3. From `shuttle` in `west`, `http://probe.starfleet-085-040-03-01.svc.clusterset.local` must be answered by `probe from west` and `probe from east`.
4. From `shuttle` in `west`, `http://probe.starfleet-085-040-03-01.svc.cluster.local` must still be answered only by `probe from west`.

Do not add the `service.cilium.io/global` annotation to any Service, and do not change the Deployments or the pods.
