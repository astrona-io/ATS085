---
estimated_duration: 30m
---

# Lab: Move The Gateway Node By Changing Labels

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-030/module-20/labs/lab-02
astrona submit -c sections/section-030/module-20/labs/lab-02
astrona destroy ats-085-lab-030-02-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-label-on-worker2.sh` | Only the node ...-worker2 has the label egress-node=true |
| `validate-policy-unchanged.sh` | The policy starfleet-egress still selects the gateway by the label egress-node=true |
| `validate-entry-names-worker2.sh` | The egress entry for shuttle names the address of worker2 as gateway |
