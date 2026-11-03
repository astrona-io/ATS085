---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Serve HTTPS And Redirect HTTP On A Gateway

Solve this question on: `terminal`

The Gateway `starfleet-gateway` of the class `cilium` has one HTTP listener on port 80. The Secret `scout-tls` in `starfleet` holds a self-signed certificate for `scout.starfleet.test`. The Services `scout-v1` and `scout-v2` answer on port 80, and no route exists.

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-01-02)"
```

Change the cluster so that:

1. The Gateway has a second listener named `https` on port 443 with the protocol `HTTPS`, the hostname `scout.starfleet.test`, TLS mode `Terminate` and the certificate in the Secret `scout-tls`. Keep the listener `http`.
2. An `HTTPRoute` attached to the listener `https` for the host `scout.starfleet.test` sends all requests to `scout-v1`.
3. An `HTTPRoute` attached to the listener `http` for the same host redirects every request to HTTPS with the status code `301`.

When you finish, the Gateway must be `Programmed`, an HTTPS request from `shuttle` must be answered by `scout v1`, and a plain HTTP request must receive a `301` redirect. Do not change the Services or the Deployments.
