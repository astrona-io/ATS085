---
estimated_duration: 60m
---

# Lab: Serve Two Models And A Pool Through One Gateway

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-010/capstone/labs/lab-01
astrona submit -c sections/section-010/capstone/labs/lab-01
astrona destroy ats-085-lab-010-cap-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-large-backend-exists.sh` | An AIServiceBackend model-large with the OpenAI schema points at the Backend model-large |
| `validate-models-route-has-both-rules.sh` | The AIGatewayRoute routes both models by the x-ai-eg-model header |
| `validate-pool-route-spec.sh` | The HTTPRoute pool-route matches pool.starfleet.test, targets the InferencePool and sets a 120s timeout |
| `validate-pool-route-accepted.sh` | The pool route is Accepted and its references are resolved |
| `validate-small-and-large-answer.sh` | shuttle receives HTTP 200 for starfleet-small and starfleet-large |
| `validate-pool-answers.sh` | shuttle receives HTTP 200 for the pool host name |
| `validate-unknown-model-refused.sh` | A request for a model without a rule does not return 200 |
