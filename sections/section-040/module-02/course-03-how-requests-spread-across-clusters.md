---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# How Requests Spread Across Clusters

With no affinity set, a global Service uses all backends of all clusters. The share of requests that each cluster gets depends on how many backends it has. This part measures that share, explains the load balancing algorithm that makes the choice, and shows how a change of replica counts moves the balance.

## The share follows the backend count

Cilium chooses a backend for each new connection. With the default algorithm, the choice is random over the list of all backends of the Service, local and remote. A cluster with more Pods behind the Service therefore receives a larger share. Two Pods in each cluster give each cluster about half of the requests. Four Pods in `east` and two in `west` give `east` about two thirds.

Measure it in the playground. The Service `scout` is global in both clusters and has two Pods in each.

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n starfleet annotate svc scout service.cilium.io/affinity- 
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 60); do curl -s -m 3 http://scout; done' | sort | uniq -c
```

The first command removes the affinity annotation if it is set, so the Service uses all backends. The second counts the answers. The two lines are `scout from west` and `scout from east`, and the counts are close to equal. A random choice does not give exactly 30 and 30.

## Change the balance by scaling

Scale `scout` in `east` to four Pods and measure again:

```sh
kubectl --context <east-context> -n starfleet scale deployment scout --replicas=4
kubectl --context <east-context> -n starfleet rollout status deployment/scout
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 60); do curl -s -m 3 http://scout; done' | sort | uniq -c
```

The count of `scout from east` now is about twice the count of `scout from west`. Restore the replicas when you finish:

```sh
kubectl --context <east-context> -n starfleet scale deployment scout --replicas=2
```

The lesson is that balance between clusters is a side effect of replica counts, unless affinity sets a preference. If a cluster must receive a fixed share, scale the clusters to match the share, or use local affinity.

## Random and Maglev

The datapath has two algorithms for the choice of a backend. The algorithm `random` picks a backend at random for each new connection. The algorithm `maglev` uses a consistent hash: a fixed function maps the connection to a backend, and when a backend is added or removed, only a small share of connections moves. Maglev suits setups where several nodes or load balancers must make the same choice, such as an external load balancer in front of the cluster. It is set in the Helm values with `loadBalancer.algorithm`.

Read the setting in the agent:

```sh
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg config --all | grep -i 'LBAlgorithm\|bpf-lb-algorithm'
```

The value depends on the installation. The default is `random`.

## Connections and long requests

The choice is made once for each connection, not for each request. An HTTP client that keeps one connection open and sends many requests through it sends all of them to the same backend. A test that uses `curl` in a loop opens a new connection each time, so the loop shows the spread. A real client with a connection pool shows less spread. For fair balancing of long-lived connections, use a layer 7 proxy or reconnect periodically.

```mermaid
flowchart TB
    C["client connection"] --> L["Cilium datapath"]
    L -->|"random over all backends"| W["west backends"]
    L -->|"random over all backends"| E["east backends"]
```

The diagram shows one list of backends that contains the Pods of both clusters.

## What to remember

For a global Service without affinity, the share of each cluster follows its number of backends. The datapath chooses a backend per connection with a random or Maglev algorithm. Changing the replica counts changes the balance, and a long-lived connection stays on one backend. Affinity overrides this default, and the next topic is how to check each cluster and the connection between them.

## Common pitfalls

> [!WARNING]
> A small sample, such as ten requests, does not show the share reliably. A client with a connection pool tests the balance badly, so measure with new connections. Scaling one cluster for another reason changes the share of every other cluster for global Services.
