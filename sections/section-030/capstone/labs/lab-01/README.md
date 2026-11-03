---
estimated_duration: 60m
---

# Lab: Build An Egress Path For One Team

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-030/capstone/labs/lab-01
astrona submit -c sections/section-030/capstone/labs/lab-01
astrona destroy ats-085-lab-030-cap-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-gateway-labelled.sh` | Only the node ...-worker carries egress-node=true |
| `validate-policy-selector.sh` | The policy selects app=shuttle in the namespace starfleet only |
| `validate-policy-destinations.sh` | The destination is 198.51.100.0/24 and 198.51.100.0/28 is excluded |
| `validate-policy-gateway.sh` | The gateway selects egress-node=true and uses the interface eth0 |
| `validate-shuttle-has-entry.sh` | The agent lists an entry for shuttle that names the gateway node |
| `validate-decoy-has-no-entry.sh` | decoy has no egress entry |
| `validate-dock-has-no-entry.sh` | dock in the namespace harbor has no egress entry |
