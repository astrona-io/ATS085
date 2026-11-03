---
estimated_duration: 30m
---

# Lab: Serve HTTPS And Redirect HTTP On A Gateway

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-020/module-01/labs/lab-02
astrona submit -c sections/section-020/module-01/labs/lab-02
astrona destroy ats-085-lab-020-01-02
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-https-listener.sh` | The Gateway has a listener named https on port 443 that terminates TLS with the Secret scout-tls |
| `validate-gateway-programmed.sh` | The Gateway is Programmed |
| `validate-https-answers.sh` | An HTTPS request for scout.starfleet.test is answered by scout v1 |
| `validate-http-redirects.sh` | A plain HTTP request is redirected to HTTPS with status 301 |
