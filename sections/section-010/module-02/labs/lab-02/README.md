---
estimated_duration: 30m
---

# Lab: Set Request Priority With InferenceObjective

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-010/module-02/labs/lab-02
astrona submit -c sections/section-010/module-02/labs/lab-02
astrona destroy ats-085-lab-010-02-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-model-answers-through-pool.sh` | shuttle receives HTTP 200 for starfleet-llama through the gateway |
| `validate-route-conditions-true.sh` | The route is Accepted and its references are resolved |
| `validate-chat-objective.sh` | An InferenceObjective named chat with priority 10 targets llama-pool |
| `validate-batch-objective.sh` | An InferenceObjective named batch with priority -5 targets llama-pool |
