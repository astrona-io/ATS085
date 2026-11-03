---
estimated_duration: 30m
---

# Lab: Route Requests With An Ingress

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-020/module-01/labs/lab-01
astrona submit -c sections/section-020/module-01/labs/lab-01
astrona destroy ats-085-lab-020-04-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-ingress-uses-cilium.sh` | The Ingress scout uses the class cilium and has an address |
| `validate-host-rule.sh` | The Ingress has the host scout.starfleet.test with a path to scout-v2 |
| `validate-v2-path.sh` | A request for /v2 with the host scout.starfleet.test is answered by scout v2 |
| `validate-v1-path.sh` | A request for /v1 with the host scout.starfleet.test is answered by scout v1 |
| `validate-default-backend.sh` | A request for another host is answered by scout v1 through the default backend |
