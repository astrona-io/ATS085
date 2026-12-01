# Failover, Affinity And Shared Services (Playground)

- **Slug:** ats-085-playground-040-02
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Two kind clusters, west and east, with Cilium 1.21.0-pre.4 and Cluster Mesh connected. The Services probe, bridge and scout are global in both clusters.

## Run it

```sh
astrona run -c sections/section-040/module-20/playground
astrona destroy ats-085-playground-040-02
```
