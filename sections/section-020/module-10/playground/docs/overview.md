# Overview: Gateway API Routing With Cilium (Playground)

This is a playground, not a lab. It starts a fresh two-node kind cluster (Kubernetes v1.35.0) with Cilium 1.20.4 as the network plugin and the Gateway API on. There is no task, no `astrona submit` and no pass or fail.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-020-01)"
```

## What is in the cluster

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployments and Services `scout-v1`, `scout-v2` | Two versions of one application |
| `starfleet` | Gateway `starfleet-gateway` | A listener on port 80; no route |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |
| cluster | CiliumLoadBalancerIPPool `starfleet-pool` | Addresses 192.168.250.200 to 192.168.250.220 |

## Practice tasks

- Read the gateway status and the Service that Cilium created for it.
- Create an `HTTPRoute` with a default rule, a path rule and a header rule, and send a request for each.
- Add weights of 90 and 10 and count the answers of forty requests.
- Break a route on purpose with a wrong Service port and read the `ResolvedRefs` condition.
