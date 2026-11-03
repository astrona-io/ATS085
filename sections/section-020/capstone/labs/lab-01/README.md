---
estimated_duration: 60m
---

# Lab: Publish A Gateway On A Local Address

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-020/capstone/labs/lab-01
astrona submit -c sections/section-020/capstone/labs/lab-01
astrona destroy ats-085-lab-020-cap-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-pool-spec.sh` | The pool starfleet-pool has the block 192.168.250.200 to 192.168.250.220 |
| `validate-gateway-has-address.sh` | The Gateway has an address inside the range |
| `validate-policy-spec.sh` | The policy announces load balancer addresses on ^eth[0-9]+ |
| `validate-lease-exists.sh` | A lease with the prefix cilium-l2announce- exists |
| `validate-route-accepted.sh` | The route scout-route is Accepted and its references are resolved |
| `validate-default-goes-to-v1.sh` | A request for / returns scout v1 |
| `validate-v2-path-goes-to-v2.sh` | A request for /v2 returns scout v2 |
