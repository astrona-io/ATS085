---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Checking The Health Of The Mesh

Failover and balance work only while the clusters are connected. When the connection breaks, a client keeps using remote backends that it last learned about, and it can get stale answers. This part gives a routine to check the mesh from the outside in: the status command, the agent, the mesh API server, and an end-to-end test.

## What runs in each cluster

Each cluster runs a component named `clustermesh-apiserver`. It is a Deployment in `kube-system` that holds the state that the cluster shares: nodes, identities, Services and endpoints. The agents of the other clusters connect to it. The component stores the state in an etcd database. Each agent also reads from a local copy of the remote state, so a short network break does not erase it.

Look at the components in the playground.

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n kube-system get deployment clustermesh-apiserver
kubectl --context <west-context> -n kube-system get svc clustermesh-apiserver
```

The Service has the type `NodePort` in the playground, so the other cluster can reach it on a node address. In a real setup it is usually a `LoadBalancer` Service.

## The status command

The Cilium command line tool reports the state of the mesh. Run it for both clusters:

```sh
cilium clustermesh status --context <west-context>
cilium clustermesh status --context <east-context>
```

The report lists the access to the mesh API server and the connected remote clusters, with the number of nodes, endpoints, identities and Services that it learned. Read it for two facts: that each cluster sees the other as connected, and that the counts are not zero.

The agent has its own summary:

```sh
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg status | grep -i clustermesh
```

The line names how many remote clusters are ready and how many global Services the agent knows. The exact format depends on the version.

## An end-to-end test

The status shows connections. The test shows traffic. The command `cilium connectivity test` can run checks across clusters when you give it both contexts:

```sh
cilium connectivity test --context <west-context> --multi-cluster <east-context>
```

The command deploys test workloads in temporary namespaces and checks Pod-to-Pod and Service traffic between the clusters, including policy. It takes several minutes and needs enough capacity in both clusters. It removes its own namespaces at the end, unless you tell it to keep them.

## Failure patterns

Match the symptom to the cause:

- The status shows a remote cluster as not ready: the agent cannot reach the mesh API server of the other cluster. Check the Service type, the node ports and the firewall rules between the clusters.
- The status is connected but the counts are zero: the other cluster has no Services or endpoints to share. Check that the annotation `service.cilium.io/global` is on both Services.
- Requests only reach local backends: the Service lacks the annotation in one cluster, or the affinity is set to `local`.
- Certificate errors appear in the agent log: the clusters do not share a certificate authority, or a certificate expired.

```mermaid
flowchart TB
    S["cilium clustermesh status"] -->|"not connected"| N["network and certificates"]
    S -->|"connected, counts zero"| A["annotations and Services"]
    S -->|"connected, counts ok"| T["connectivity test"]
```

The diagram shows what each result of the status command points to.

## Stale state

If the other cluster stops, the agent keeps its last copy of the remote state. Requests may still go to Pods that no longer exist, and they fail until the connection comes back or the state is cleaned. Cilium has an option to remove remote state when the connection is lost, and a client that retries finds a live backend. Do not rely on the copy as a health signal.

## What to remember

Each cluster runs a `clustermesh-apiserver` that shares its state, and agents keep a local copy of the remote state. Use `cilium clustermesh status` for the connections, `cilium-dbg status` for the agent view and `cilium connectivity test --multi-cluster` for traffic. Read the symptom to choose the cause: connection, certificates, annotations or affinity. The mesh is healthy only when the status, the counts and a real request all agree.

## Common pitfalls

> [!WARNING]
> A green status does not prove that the traffic works, because a firewall can block the data path while the control path works. Running the connectivity test in a production cluster adds test workloads, so run it in a quiet window. Different certificate authorities in two clusters stop the connection.
