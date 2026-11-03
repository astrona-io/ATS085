---
estimated_duration: 30m
---

# Lab: Export A Service With The MCS-API

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-040/module-01/labs/lab-01
astrona submit -c sections/section-040/module-01/labs/lab-01
astrona destroy ats-085-lab-040-03-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-west-export.sh` | The ServiceExport probe exists in west and bridge does not have one |
| `validate-east-export.sh` | The ServiceExport probe exists in east and bridge does not have one |
| `validate-serviceimport.sh` | Both clusters have a ServiceImport named probe |
| `validate-clusterset-name.sh` | The name probe.starfleet.svc.clusterset.local is answered by both clusters |
| `validate-local-name-stays-local.sh` | The local name probe is still answered only by the cluster of the client |
