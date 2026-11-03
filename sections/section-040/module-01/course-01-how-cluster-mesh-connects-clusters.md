---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# How Cluster Mesh Connects Clusters

This part explains what must be true before two clusters can be joined, what the Cilium command-line tool does to join them, and what you can do with the connection.

## What each cluster knows

Without a mesh, each cluster is a closed world. The Cilium agent on a node knows the Pods, Services and identities of its own cluster, because it reads them from its own Kubernetes API server. It knows nothing about the Pods in another cluster, and the routes of its network do not include the other cluster.

Cluster Mesh changes this. Each cluster runs a `clustermesh-apiserver`, which publishes the state of the cluster: its nodes, its endpoints, its identities and its Services. The agents of the other clusters connect to it and read the state. Each agent then knows the remote Pods and can send traffic to them as it does for local Pods.

```mermaid
flowchart LR
    subgraph W["cluster west"]
    AW["agents"] --> KW["kube-apiserver"]
    CW["clustermesh-apiserver"]
    end
    subgraph E["cluster east"]
    AE["agents"] --> KE["kube-apiserver"]
    CE["clustermesh-apiserver"]
    end
    AW -->|"reads remote state"| CE
    AE -->|"reads remote state"| CW
```

Each cluster reads the other's `clustermesh-apiserver`. The connection works in both directions, and neither cluster needs access to the Kubernetes API server of the other.

## The requirements

The documentation lists conditions that all clusters in a mesh must meet:

- **Unique cluster name and cluster ID.** Each cluster has `cluster.name`, which is a short name, and `cluster.id`, a number from 1 to 255. Two clusters with the same ID cannot join.
- **Non-overlapping Pod CIDRs.** A packet to a remote Pod must be routable and unambiguous. Pod ranges that overlap make the destination unclear. The playground uses 10.241.0.0/16 for `west` and 10.242.0.0/16 for `east`.
- **A shared certificate authority.** The agents of one cluster verify the `clustermesh-apiserver` of the other with TLS. The clusters must therefore trust the same certificate authority (CA), or the CA certificates of the other clusters must be copied.
- **The same datapath mode.** Both clusters use the same routing mode, for example both tunnel or both native routing.
- **Node connectivity.** The nodes of one cluster must reach the nodes of the other. In the playground both kind clusters share a container network, so they do.

Look at the configuration of each cluster:

<!-- astrona:playground:renew -->

```sh
cilium config view --context <west-context> | grep -E '^(cluster-name|cluster-id)'
cilium config view --context <east-context> | grep -E '^(cluster-name|cluster-id)'
kubectl --context <west-context> cluster-info | head -1
```

The first two commands show a different name and ID in each cluster. Contexts are the names that `kubectl config get-contexts` prints.

## Enable and connect

Two steps join the clusters. In each cluster, `cilium clustermesh enable` deploys the `clustermesh-apiserver` and a Service that exposes it. In kind there is no load balancer, so the playground uses the service type `NodePort`:

```sh
cilium clustermesh enable --context <west-context> --service-type NodePort
cilium clustermesh enable --context <east-context> --service-type NodePort
```

The second step connects them. The command copies the connection details and the certificates between the two clusters, so that each side can read the other:

```sh
cilium clustermesh connect --context <west-context> --destination-context <east-context>
```

The command connects in both directions, so you run it once for a pair. Check the result:

```sh
cilium clustermesh status --context <west-context>
```

The status lists the `clustermesh-apiserver`, its address and the connected remote clusters. Use `--wait` to wait until it is ready.

## What the connection gives you

A connected mesh gives three things, and each can be used on its own:

- **Pod IP reachability.** A Pod in one cluster can reach a Pod in the other by its IP address, if the network allows it.
- **Shared identities.** Cilium network policies can refer to the labels of Pods in the other cluster, because the identities are shared.
- **Global Services.** A Service can have backends in several clusters. The next part explains it.

You can check the first one. Read the address of a Pod in `east` and call it from `west`:

```sh
EAST_IP=$(kubectl --context <east-context> -n starfleet get pod -l app=probe -o jsonpath='{.items[0].status.podIP}')
kubectl --context <west-context> -n starfleet exec shuttle -- curl -s -m 5 http://$EAST_IP:5678
```

The answer is `probe from east`. The packet left the node of `west` and reached the Pod in `east` without a Service.

## Maintaining the mesh

Some details matter in operation. The certificates of the mesh expire, and the shared CA must be kept safe, because it signs the certificates of every cluster. When a cluster joins an existing mesh, it needs a unique ID and a Pod CIDR that does not overlap. A connection can be removed with `cilium clustermesh disconnect`. If the `clustermesh-apiserver` of a cluster is not reachable, the agents of the other clusters keep the last state that they read, so remote backends stay in the load balancer for a while. The next module explains how to control that.

## What to remember

A mesh joins clusters by letting each cluster read the state that the other publishes through its `clustermesh-apiserver`. Clusters need unique names and IDs, Pod CIDRs that do not overlap, a shared CA, the same datapath mode and node connectivity. `cilium clustermesh enable` deploys the server, and `cilium clustermesh connect` exchanges the connection details in both directions. The connection gives Pod reachability, shared identities and the base for global Services.

## Common pitfalls

> [!WARNING]
> Two clusters with the same ID or overlapping Pod CIDRs cannot be meshed. Different CAs make the TLS connection fail. A mesh that is connected but has no global Services moves no Service traffic between the clusters.
