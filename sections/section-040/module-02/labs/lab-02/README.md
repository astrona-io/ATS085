---
estimated_duration: 30m
---

# Lab: Find Why Global Services Do Not Merge

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-040/module-02/labs/lab-02
astrona submit -c sections/section-040/module-02/labs/lab-02
astrona destroy ats-085-lab-040-02-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-scout-annotated.sh` | The Service scout has service.cilium.io/global=true in west and in east |
| `validate-bridge-annotated.sh` | The Service bridge has service.cilium.io/global=true in west and in east |
| `validate-scout-merged.sh` | Requests for scout from west are answered by both clusters |
| `validate-bridge-merged.sh` | Requests for bridge from east are answered by both clusters |
