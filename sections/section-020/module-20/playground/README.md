# Addresses For Services: LB IPAM And L2 Announcements (Playground)

- **Slug:** ats-085-playground-020-02
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Two-node kind cluster with Cilium 1.21.0-pre.4 (L2 announcements on) and a LoadBalancer Service whose address is pending. No pool and no policy exist.

## Run it

```sh
astrona run -c sections/section-020/module-20/playground
astrona destroy ats-085-playground-020-02
```
