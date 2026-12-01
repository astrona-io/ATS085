---
estimated_duration: 30m
---

# Lab: Make A Service Global In Two Clusters

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-040/module-10/labs/lab-01
astrona submit -c sections/section-040/module-10/labs/lab-01
astrona destroy ats-085-lab-040-01-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-probe-global-west.sh` | The Service probe in west has the annotation service.cilium.io/global=true |
| `validate-probe-global-east.sh` | The Service probe in east has the annotation service.cilium.io/global=true |
| `validate-west-sees-both.sh` | Requests for probe from west are answered by both clusters |
| `validate-east-sees-both.sh` | Requests for probe from east are answered by both clusters |
| `validate-bridge-stays-local.sh` | Requests for bridge are answered only by the cluster of the client |
