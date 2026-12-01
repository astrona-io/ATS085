---
estimated_duration: 30m
---

# Lab: Give A Service An Address And Announce It

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-020/module-20/labs/lab-01
astrona submit -c sections/section-020/module-20/labs/lab-01
astrona destroy ats-085-lab-020-02-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-pool-spec.sh` | The pool starfleet-pool has the block 192.168.250.200 to 192.168.250.220 and selects pool=starfleet |
| `validate-service-has-address.sh` | The Service bridge has an address inside the range |
| `validate-policy-spec.sh` | The announcement policy announces load balancer addresses of Services with pool=starfleet |
| `validate-lease-exists.sh` | A lease for the Service exists with the prefix cilium-l2announce- |
| `validate-service-answers.sh` | shuttle receives the answer bridge from the address of the Service |
