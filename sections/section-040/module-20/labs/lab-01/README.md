---
estimated_duration: 30m
---

# Lab: Prefer Local Backends And Stop Offering One Service

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-040/module-20/labs/lab-01
astrona submit -c sections/section-040/module-20/labs/lab-01
astrona destroy ats-085-lab-040-02-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-scout-affinity-local.sh` | The Service scout in west has affinity local |
| `validate-bridge-not-shared.sh` | The Service bridge in west has shared false |
| `validate-still-global.sh` | All Services are still global in both clusters |
| `validate-east-unchanged.sh` | The Services in east have no affinity and no shared annotation |
| `validate-west-scout-local.sh` | Requests for scout from west are answered only by west |
| `validate-east-bridge-east-only.sh` | Requests for bridge from east are answered only by east |
| `validate-west-bridge-both.sh` | Requests for bridge from west are answered by both clusters |
