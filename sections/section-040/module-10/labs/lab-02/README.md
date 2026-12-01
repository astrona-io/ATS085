---
estimated_duration: 30m
---

# Lab: Allow Only One Cluster With A Network Policy

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-040/module-10/labs/lab-02
astrona submit -c sections/section-040/module-10/labs/lab-02
astrona destroy ats-085-lab-040-01-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-policy-west.sh` | The cluster west has a CiliumNetworkPolicy for probe that allows shuttle of the cluster west |
| `validate-policy-east.sh` | The cluster east has the same CiliumNetworkPolicy for probe |
| `validate-west-client-allowed.sh` | shuttle in west still receives answers from both clusters |
| `validate-east-client-denied.sh` | shuttle in east receives no answer from probe |
