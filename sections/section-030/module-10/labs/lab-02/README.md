---
estimated_duration: 30m
---

# Lab: Combine A Wide Egress Policy With A Specific One

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-030/module-10/labs/lab-02
astrona submit -c sections/section-030/module-10/labs/lab-02
astrona destroy ats-085-lab-030-01-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-wide-policy-excludes.sh` | The policy shuttle-wide sends 0.0.0.0/0 through the gateway and excludes the Pod network |
| `validate-specific-policy.sh` | The policy decoy-partner selects app=decoy and the destination 198.51.100.0/24 |
| `validate-shuttle-uses-wide.sh` | The egress table has the entry 0.0.0.0/0 for shuttle |
| `validate-decoy-uses-specific.sh` | The egress table has the entry 198.51.100.0/24 for decoy and no 0.0.0.0/0 entry |
