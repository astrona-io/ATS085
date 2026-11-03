---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Network Policy Across Clusters

Connecting clusters lets Pods in one cluster reach Pods in the other. It also removes the cluster boundary as a security control. A Pod in `east` can now send traffic to the backends of a global Service in `west`. This part shows how Cilium identifies a Pod by its labels and its cluster, and how a network policy allows or denies traffic between clusters.

## Identities contain the cluster

Cilium does not match policies on IP addresses. It gives each group of Pods with the same labels a numeric security identity, and the datapath compares identities. In a Cluster Mesh, all clusters share the identity space through the mesh, so an identity is the same in every cluster for the same label set. Cilium adds the label `io.cilium.k8s.policy.cluster` with the cluster name to every identity. That label lets a policy tell a Pod of `west` from a Pod with the same labels in `east`.

Read the cluster name that every Pod carries. The playground has the Pod `shuttle` in both clusters.

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg endpoint list
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg identity list
```

The identity list includes the identities of both clusters. Find the line for the labels of `shuttle`: it carries `k8s:io.cilium.k8s.policy.cluster=west` or `=east`.

## A policy that allows only the local cluster

Without a policy, any Pod can reach `probe`. Allow traffic to the `probe` Pods only from `shuttle` Pods of the cluster that runs the policy. Save this as `cnp-probe-ingress.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: probe-from-shuttle
  namespace: starfleet
spec:
  endpointSelector:
    matchLabels:
      app: probe
  ingress:
  - fromEndpoints:
    - matchLabels:
        app: shuttle
        io.cilium.k8s.policy.cluster: west
```

Apply it in `west`:

```sh
kubectl --context <west-context> apply -f cnp-probe-ingress.yaml
```

The policy selects the `probe` Pods in `west` and allows ingress only from `shuttle` Pods in `west`. The `shuttle` of `east` has a different value in the cluster label, so its traffic to the `west` Pods is denied. Test from both clusters. Mark `probe` global in both clusters first, so each client can reach the backends of the other:

```sh
kubectl --context <west-context> -n starfleet annotate svc probe service.cilium.io/global=true --overwrite
kubectl --context <east-context> -n starfleet annotate svc probe service.cilium.io/global=true --overwrite
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
kubectl --context <east-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
```

The client in `west` can reach the backends in `west`. The client in `east` is blocked from the `west` backends by this policy. The `east` backends have no policy, so they still answer. Count the answers to see the effect.

## Policies are enforced where the destination runs

Each cluster enforces the policies of its own Pods. A policy in `west` protects the `west` Pods. It does not protect the `east` Pods, so the `east` cluster must have its own policy, or the Pods stay open. For a mesh, apply the same policy in both clusters, with the cluster name changed where it appears. Tools such as GitOps (keeping manifests in a Git repository and syncing them to each cluster) help keep the policies equal.

```mermaid
flowchart TB
    S["shuttle in east"] -->|"identity has cluster=east"| P["probe in west"]
    P -->|"policy in west checks cluster label"| D["deny"]
```

The diagram shows that the destination cluster checks the cluster label of the source identity.

## Allow another cluster on purpose

To allow `east` clients as well, add them to the policy with their own cluster value. A list of `fromEndpoints` entries is an OR, so list one entry for each cluster that may connect. To allow every cluster, leave the cluster label out of the selector, and the identities of all clusters match.

## What to remember

An identity in Cluster Mesh includes the cluster name in the label `io.cilium.k8s.policy.cluster`. A policy matches on that label to allow one cluster and deny the others. Each cluster enforces only the policies that it has, so a global Service needs a matching policy in every cluster that runs backends. Without the cluster label, a policy matches Pods of every cluster. A global Service also needs a name that every cluster resolves, which is the next topic.

## Common pitfalls

> [!WARNING]
> A policy without the cluster label also allows the Pods with the same labels in every connected cluster. A policy that exists only in one cluster protects only that cluster. Test from both clusters after you apply a policy, because a missing rule fails silently as a timeout.
