---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Affinity And Failover

By default a global Service balances over all backends in all clusters, with no preference. This part explains how to prefer the local cluster, how to prefer a remote one and how the traffic fails over.

## The default

Look at a global Service in the playground. Each cluster has two backends, so a client in `west` meets four:

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://scout; done' | sort | uniq -c
```

The result has `scout from west` and `scout from east`, in roughly equal numbers. Every request has the same chance to go to any of the four Pods, even though two of them are in another cluster, which is farther away and often has a cost for the traffic between the sites.

## The affinity annotation

The annotation `service.cilium.io/affinity` sets which backends a Service prefers. It has three values:

- `local` prefers the backends in the cluster of the client. Remote backends are used only if no local backend is available.
- `remote` prefers the backends of the other clusters. Local backends are used only if no remote backend is available.
- `none` is the default. All backends are equal.

Set it in `west` for the Service `scout`:

```sh
kubectl --context <west-context> -n starfleet annotate svc scout service.cilium.io/affinity=local
```

The annotation applies to the Service in the cluster where you set it, and it controls the choice of the clients of that cluster. The clients in `east` are not affected, unless you set the annotation there too. This lets each cluster decide for its own clients.

Repeat the test:

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://scout; done' | sort | uniq -c
```

All answers are `scout from west`. The same test from `east` still shows both clusters, because `east` has no preference.

## Failover

Local affinity does not mean local only. If all local backends become unavailable, the remote backends take over. Try it in `west`. Scale the local Deployment to zero:

```sh
kubectl --context <west-context> -n starfleet scale deployment scout --replicas=0
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://scout; done' | sort | uniq -c
```

The answers are now `scout from east`, because no local backend exists. Scale the Deployment back:

```sh
kubectl --context <west-context> -n starfleet scale deployment scout --replicas=2
```

When the local Pods are ready again, the answers return to `scout from west`. The switch happens in the datapath as soon as the agent sees the change of the backends. No DNS change and no client restart is needed.

## Read the preference in the agent

The agent can show the affinity. Run it in `west`:

```sh
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg service list --clustermesh-affinity
```

The output marks the preferred backends with `(preferred)`. With local affinity the backends in `west` are marked. This check shows the cause without sending any request, so it also works when the backends are idle.

## How the choice is made

The decision happens in the eBPF datapath on the node of the client, when the client opens a connection to the Service address. The agent has a list of backends for the Service. With affinity `none` it picks from the whole list. With `local` it picks from the local backends if any exist, and only from the remote ones when the local list is empty. The choice is made for each new connection, so a connection that is already open keeps its backend. After a failover or a failback, long-lived connections finish on the old backend until they close.

This explains two things that you may see in a test. First, a single `curl` for each request opens a new connection, so the answers follow the new preference at once. Second, a client that holds a connection open, such as one with keep-alive, can stay on a remote backend for a while after the local Pods are back.

## A worked example

A team runs a payment API in two clusters, `west` and `east`, and a client in each cluster. The team wants three properties: clients use the API in their own cluster, they survive the loss of a whole cluster, and traffic between the sites is rare because it costs money.

The setting is `service.cilium.io/global: "true"` and `service.cilium.io/affinity: local` on the Service in both clusters. In normal operation each client talks to its own cluster, and no traffic crosses the link. If the API Pods in `west` all fail, the clients in `west` use the Pods in `east` until the local Pods return. The clients in `east` are not affected.

If the team had used the default, half of all requests would cross the link, and a slow link would slow down half of the requests even when both clusters are healthy.

## Choosing a value

Use `local` for most services that run in several clusters for resilience. The client keeps the traffic in its own cluster, and the other cluster is a safety net. Use `remote` when a cluster should use a service that lives somewhere else, for example a shared data service, and fall back to a local copy when it fails. Use `none` when the clusters are equal and the traffic between them is cheap.

Affinity is a preference and not a limit. If you must never send traffic to another cluster, do not make the Service global in that cluster at all.

## What to remember

The annotation `service.cilium.io/affinity` has the values `local`, `remote` and `none`. It affects the clients of the cluster where it is set. With `local`, remote backends are used only when no local backend is available, so the Service fails over by itself. `cilium-dbg service list --clustermesh-affinity` shows the preferred backends. Affinity prefers, it does not forbid.

## Common pitfalls

> [!WARNING]
> Affinity set in one cluster does not change the clients in the other. Failover needs a healthy remote backend, so a Service that is down in both clusters has nowhere to go. Scale a Deployment back after a failover test, or the next test starts from a broken state.
