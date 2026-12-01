# Exposing A Gateway With Cilium (Playground)

- **Slug:** ats-085-playground-020-01
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Two-node kind cluster with Cilium 1.21.0-pre.4 (Gateway API on), an address pool, a Gateway with a route to scout-v1, two versions of an application and a client pod.

## Run it

```sh
astrona run -c sections/section-020/module-10/playground
astrona destroy ats-085-playground-020-01
```
