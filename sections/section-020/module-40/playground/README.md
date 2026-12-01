# Ingress With Cilium (Playground)

- **Slug:** ats-085-playground-020-04
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Two-node kind cluster with Cilium 1.21.0-pre.4 (Ingress controller and Gateway API on), an address pool, no Ingress, two versions of an application and a client pod.

## Run it

```sh
astrona run -c sections/section-020/module-10/playground
astrona destroy ats-085-playground-020-04
```
