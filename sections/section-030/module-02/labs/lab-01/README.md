---
estimated_duration: 30m
---

# Lab: Narrow An Egress Policy

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-030/module-02/labs/lab-01
astrona submit -c sections/section-030/module-02/labs/lab-01
astrona destroy ats-085-lab-030-02-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-policy-selector.sh` | The policy selects egress=required in the namespace starfleet |
| `validate-policy-destination.sh` | The destination is only 198.51.100.0/24 |
| `validate-policy-excluded.sh` | The range 198.51.100.0/28 is excluded |
| `validate-policy-gateway-kept.sh` | The gateway selector and the interface are unchanged |
| `validate-shuttle-has-entry.sh` | The agent lists an entry for shuttle with the destination 198.51.100.0/24 |
| `validate-decoy-has-no-entry.sh` | The Pod decoy has no egress entry |
