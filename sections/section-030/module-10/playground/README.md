# A Stable Source Address With An Egress Gateway (Playground)

- **Slug:** ats-085-playground-030-01
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Three-node kind cluster with Cilium 1.21.0-pre.4 and the egress gateway enabled. The worker ...-worker is labelled egress-node=true, and the Pods shuttle and decoy run on ...-worker2. No policy exists.

## Run it

```sh
astrona run -c sections/section-030/module-10/playground
astrona destroy ats-085-playground-030-01
```
