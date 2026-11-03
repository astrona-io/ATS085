---
estimated_duration: 30m
---

# Lab: Select Services And Share An Address

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-020/module-02/labs/lab-02
astrona submit -c sections/section-020/module-02/labs/lab-02
astrona destroy ats-085-lab-020-02-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-pool-selector.sh` | The pool starfleet-pool has the range 192.168.250.200-220 and selects the label pool=starfleet |
| `validate-sharing-keys.sh` | Both Services have the sharing key bridge-front |
| `validate-same-address.sh` | Both Services have the same address from the range |
