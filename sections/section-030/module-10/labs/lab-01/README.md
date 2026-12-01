---
estimated_duration: 30m
---

# Lab: Send A Pod Through The Egress Gateway

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-030/module-10/labs/lab-01
astrona submit -c sections/section-030/module-10/labs/lab-01
astrona destroy ats-085-lab-030-01-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-policy-selectors.sh` | The policy selects the Pods with app=shuttle in the namespace starfleet |
| `validate-policy-destination.sh` | The policy sends 198.51.100.0/24 through the gateway |
| `validate-policy-gateway.sh` | The gateway selects egress-node=true and uses the interface eth0 |
| `validate-shuttle-has-entry.sh` | The agent on the node of shuttle lists an egress entry for shuttle |
| `validate-decoy-has-no-entry.sh` | The Pod decoy has no egress entry |
