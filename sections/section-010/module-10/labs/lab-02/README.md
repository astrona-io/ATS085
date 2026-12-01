---
estimated_duration: 30m
---

# Lab: Add Token Costs And A Provider Credential

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-010/module-10/labs/lab-02
astrona submit -c sections/section-010/module-10/labs/lab-02
astrona destroy ats-085-lab-010-01-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-small-model-answers.sh` | shuttle receives HTTP 200 for the model starfleet-small |
| `validate-large-model-answers.sh` | shuttle receives HTTP 200 for the model starfleet-large |
| `validate-cost-total-token.sh` | The route starfleet-models records the total token count as llm_total_token |
| `validate-security-policy.sh` | A BackendSecurityPolicy of type APIKey uses the Secret model-large-key for model-large |
