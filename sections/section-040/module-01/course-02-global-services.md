---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Global Services

A connected mesh knows the Pods of every cluster. A global Service is what puts those Pods behind one Service name. This part explains the annotation, the merge rule and the way to check the result.

## One name, many clusters

A normal Service selects Pods in its own cluster. In a mesh, a client usually wants to call `probe` in the namespace `starfleet` and get an answer from any healthy `probe` Pod, in whichever cluster it runs. A global Service does this.

Look at the situation in the playground. Both clusters have a `probe` Service, and each answers with its own cluster name:

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
```

All ten answers are `probe from west`. The Service of `east` is not involved, even though the mesh is connected.

## The annotation

A Service becomes global when it has this annotation:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: probe
  namespace: starfleet
  annotations:
    service.cilium.io/global: "true"
```

Apply it in `west` and in `east`:

```sh
kubectl --context <west-context> -n starfleet annotate svc probe service.cilium.io/global=true
kubectl --context <east-context> -n starfleet annotate svc probe service.cilium.io/global=true
```

## The merge rule

Cilium merges Services by name and namespace. The Services `starfleet/probe` in `west` and `starfleet/probe` in `east` become one global Service when both have the annotation. Each agent keeps the Service address of its own cluster, and it adds the remote backends to the list of backends.

Three consequences follow:

- **Both sides must opt in.** If only `west` has the annotation, `east` does not export its backends to the mesh and `west` sees no remote backends. A mismatch is a common reason for a Service that does not merge.
- **The name and namespace must match.** A Service `probe` in the namespace `starfleet` in one cluster and in the namespace `fleet` in the other do not merge.
- **The Service definition is not synchronised.** Each cluster keeps its own Service object. Cilium shares the backends, not the ports or the selectors. Give the Services the same ports in each cluster.

## What the client sees

The client still uses the local name `probe` and the local Service address. The load balancer in the eBPF datapath now chooses among the local backends and the remote backends of the global Service. No application change and no extra DNS name are needed.

Repeat the test:

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 3 http://probe; done' | sort | uniq -c
```

The result has both `probe from west` and `probe from east`, in roughly equal numbers, because both clusters have two backends. Run the same test in `east` to see that the merge is symmetric.

## Verify in the agent

The agent lists the Service and its backends. The remote backends show the address of a Pod of the other cluster:

```sh
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg service list
```

The line of the `probe` Service address lists four backends in `west`: the two local Pods and the two remote Pods. Before the annotation it listed two. Compare the backend addresses with the Pod addresses of `east`.

## Other ways to see it

The command `cilium-dbg service list` shows the backends of every Service, which gives a quick check that is independent of requests. A request test is the check that matches what the client sees. Use both: the list for the cause, and the requests for the effect.

If the Service does not merge, check in this order:

1. The annotation is on the Service in both clusters, and the value is exactly `true`.
2. The namespace and the Service name are the same in both clusters.
3. `cilium clustermesh status` shows the remote cluster as connected.
4. The Pods behind the Service in the other cluster are ready. Cilium does not use backends that are not ready.

## What to remember

A global Service is made of the Services with the same name and namespace in the clusters of a mesh, when each of them has `service.cilium.io/global: "true"`. Cilium shares the backends and not the Service object. The client uses its local Service name, and the load balancer chooses among local and remote backends. Verify with `cilium-dbg service list` and with repeated requests that show answers from both clusters.

## Common pitfalls

> [!WARNING]
> The annotation must be on the Service in every cluster that takes part. A different namespace or name means no merge. A Service without the annotation stays local, even if a Service with the same name is global somewhere else.
