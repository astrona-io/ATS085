# Multi-Cluster Services API (Playground)

- **Slug:** ats-085-playground-040-03
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Two kind clusters, west and east, with Cilium 1.21.0-pre.4 and Cluster Mesh connected. Both have the Services probe, bridge and scout in starfleet and a client Pod shuttle. MCS-API support is on. No Service is exported.

## Run it

```sh
astrona run -c sections/section-040/module-10/playground
astrona destroy ats-085-playground-040-03
```
