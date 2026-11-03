---
estimated_duration: 30m
---

# Lab: Route Requests With An HTTPRoute

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-020/module-01/labs/lab-01
astrona submit -c sections/section-020/module-01/labs/lab-01
astrona destroy ats-085-lab-020-01-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-route-accepted.sh` | The HTTPRoute scout-route is Accepted and its references are resolved |
| `validate-route-has-three-rules.sh` | The route attaches to starfleet-gateway and has a path rule and a header rule |
| `validate-default-goes-to-v1.sh` | A request for / is answered by scout v1 |
| `validate-canary-goes-to-v2.sh` | A request for /canary is answered by scout v2 |
| `validate-header-goes-to-v2.sh` | A request with the header x-team: bridge is answered by scout v2 |
