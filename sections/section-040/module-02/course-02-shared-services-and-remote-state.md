---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Shared Services And Remote State

Affinity controls what a cluster chooses. This part covers the other side: what a cluster offers to the others, and what a cluster does with the state it has read from a remote cluster.

## Consume without offering

By default a global Service is shared. Each cluster adds its backends to the mesh, and every other cluster can use them. Sometimes a cluster should use the backends of others but must not offer its own. An example is a cluster with a small copy of a service that you do not want to put under the load of the whole mesh, or a cluster that should not be a target at all.

The annotation `service.cilium.io/shared` controls this:

```yaml
metadata:
  annotations:
    service.cilium.io/global: "true"
    service.cilium.io/shared: "false"
```

With `shared` set to `"false"`, the cluster does not offer its local backends to the other clusters. It can still see and use the remote backends. Set it in `west` for the Service `bridge`:

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n starfleet annotate svc bridge service.cilium.io/shared=false
```

Now test from both clusters:

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://bridge; done' | sort | uniq -c
kubectl --context <east-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://bridge; done' | sort | uniq -c
```

`west` still receives answers from both clusters: its own backends and the backends of `east`. `east` receives only `bridge from east`, because `west` no longer offers its backends. The effect is one-way, and that is its purpose.

## Combine the settings

The two annotations are independent, and you can combine them for a clear picture of the traffic:

| Setting in a cluster | Offers its backends | Prefers |
| --- | --- | --- |
| global, shared, affinity `none` | yes | nothing |
| global, shared, affinity `local` | yes | its own backends |
| global, `shared: "false"` | no | nothing, unless affinity is also set |
| global, `shared: "false"`, affinity `remote` | no | the remote backends |

The last row describes a cluster that consumes a service from elsewhere and does not run any traffic for others.

## What a cluster remembers

The agents read the state of the remote clusters and keep a copy. If the connection to the remote cluster breaks, the agents continue with the last state that they read, which means that they continue to send traffic to the backends that they knew. This is useful for a short break, because the traffic does not stop. It is a problem if the remote cluster is really gone, because requests go to backends that no longer exist.

The Helm value `clustermesh.cacheTTL` limits how long the agents keep remote state after the connection is lost. Its default is `0s`, which means that the agents keep the state without a time limit. A value such as `5m` makes them drop the remote backends after five minutes of silence, and local backends take over. Choose the value from the time that you accept for a short outage and the cost of sending requests to missing backends.

## A worked example

A team runs an analytics service in `east` and a small cache copy in `west`. The `west` copy is only a backup, and the team does not want it to receive traffic from `east`, because it is too small. At the same time, clients in `west` should prefer the big service in `east` and use the local copy only if `east` fails.

The setting in `west` is `global: "true"`, `shared: "false"` and `affinity: remote`. The setting in `east` is `global: "true"`. Now `east` does not see the backends of `west`, and the clients in `west` use the backends of `east` first. If all the backends in `east` become unavailable, the clients in `west` fall back to their local copy.

The example shows the point of having two annotations. One describes what a cluster offers, and the other describes what a cluster chooses.

## What the annotations do not do

The annotations do not copy Pods, they do not move data and they do not check the health of the application. Cilium uses the readiness of the Pods to decide whether a backend is available. A Pod that is ready but returns errors stays a backend. For health that goes beyond readiness, use readiness probes that reflect the real state of the application.

## Verify and troubleshoot

Use both checks, the request test and the agent:

```sh
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg service list --clustermesh-affinity
kubectl --context <west-context> -n starfleet get svc bridge -o jsonpath='{.metadata.annotations}{"\n"}'
```

The first shows the backends and their preference. The second shows the annotations that the Service actually has. If a behaviour does not match what you expect, check:

1. The annotation name and the value are spelled exactly. A value of `False` or `no` is not `false`.
2. The annotation is on the Service in the cluster that you want to change. Setting `shared` in `east` does not stop `west` from offering its backends.
3. Both clusters still have `service.cilium.io/global: "true"`. Without it the Service is local.
4. The agents have read the change. It takes a few seconds, so repeat the test.

## What to remember

`service.cilium.io/shared: "false"` stops a cluster from offering its backends, and the cluster still uses the remote ones. Affinity and `shared` are independent annotations on the Service of each cluster. The agents keep remote state when the connection breaks, for as long as `clustermesh.cacheTTL` allows, and its default `0s` keeps it without limit. Always check with requests and with the agent.

## Common pitfalls

> [!WARNING]
> `shared: "false"` set in one cluster hides that cluster's backends from the others, and a client in that cluster still sees the remote backends. Do not expect it to make the Service local. A cache time of `0s` can keep dead backends in use after a remote cluster is lost.
