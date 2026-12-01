---
estimated_duration: 30m
---

# Lab: Serve A Model Through An InferencePool

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-010/module-20/labs/lab-01
astrona submit -c sections/section-010/module-20/labs/lab-01
astrona destroy ats-085-lab-010-02-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-route-targets-pool.sh` | The HTTPRoute llama-route sends all paths to the InferencePool llama-pool |
| `validate-route-has-timeout.sh` | The rule has a request timeout of 120 seconds |
| `validate-route-conditions-true.sh` | The route is Accepted and its references are resolved |
| `validate-model-answers-through-pool.sh` | shuttle receives HTTP 200 for starfleet-llama through the gateway |
| `validate-pool-untouched.sh` | The pool still selects three ready model servers behind the endpoint picker |
