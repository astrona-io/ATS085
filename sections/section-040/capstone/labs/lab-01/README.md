---
estimated_duration: 60m
---

# Lab: Design The Traffic Between Two Clusters

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-040/capstone/labs/lab-01
astrona submit -c sections/section-040/capstone/labs/lab-01
astrona destroy ats-085-lab-040-cap-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-all-global.sh` | probe, scout and bridge are global in both clusters |
| `validate-scout-affinity-local.sh` | scout in west has affinity local |
| `validate-bridge-not-shared.sh` | bridge in west has shared false |
| `validate-east-defaults.sh` | The Services in east have no affinity and no shared annotation |
| `validate-west-view.sh` | From west: probe and bridge show both clusters, scout only west |
| `validate-east-view.sh` | From east: probe and scout show both clusters, bridge only east |
