---
estimated_duration: 30m
---

# Lab: Route LLM Requests By Model Name

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-010/module-10/labs/lab-01
astrona submit -c sections/section-010/module-10/labs/lab-01
astrona destroy ats-085-lab-010-01-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-large-backend-exists.sh` | An AIServiceBackend model-large with the OpenAI schema points at the Backend model-large |
| `validate-route-has-both-rules.sh` | The AIGatewayRoute has a rule for each model and a header match on x-ai-eg-model |
| `validate-small-model-answers.sh` | shuttle receives HTTP 200 for the model starfleet-small |
| `validate-large-model-answers.sh` | shuttle receives HTTP 200 for the model starfleet-large |
| `validate-unknown-model-refused.sh` | A request for a model without a rule does not return 200 |
