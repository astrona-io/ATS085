# Selecting Pods, Destinations And Gateways (Playground)

- **Slug:** ats-085-playground-030-02
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Three-node kind cluster with Cilium 1.21.0-pre.4 and the egress gateway enabled. A wide policy selects every Pod in starfleet and every destination.

## Run it

```sh
astrona run -c sections/section-030/module-20/playground
astrona destroy ats-085-playground-030-02
```
