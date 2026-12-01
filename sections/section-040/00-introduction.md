# Cross-Cluster Service Discovery And Load Balancing

Picture an application that runs in two clusters, one in each data centre. A client in the first cluster calls a Service by its usual name. When every backend in its own cluster is busy or broken, the request fails, even though healthy backends wait in the other cluster. Out of the box, a Kubernetes Service knows only the pods of its own cluster.

Cilium Cluster Mesh connects clusters so that a Service can reach backends in all of them. Each cluster keeps its own control plane, and the Cilium agents learn about the pods and Services of the other clusters. You decide which Services cross the cluster boundary and how traffic spreads between clusters. The Multi-Cluster Services API (MCS-API) is the Kubernetes way to do the same with `ServiceExport` and `ServiceImport` objects and a `clusterset.local` name.

Traffic across clusters needs care. A Service is shared only when every cluster agrees, one wrong annotation key silently keeps a cluster out, and a network policy must say which cluster a client comes from.

## What you will learn

- **Connecting Clusters And Discovering Global Services.** What Cluster Mesh needs, how to connect two clusters with the `cilium` command-line tool, how a global Service merges the backends of both clusters, and how a network policy admits clients of one cluster only.
- **Failover, Affinity And Shared Services.** Prefer local or remote backends with the affinity annotation, fail over to another cluster, stop a cluster from offering its backends, and find out why a Service does not merge.
- **Multi-Cluster Services API.** Export a Service with a `ServiceExport`, read the `ServiceImport` that Cilium creates, call the `clusterset.local` name, and choose between global Services and the MCS-API.

## How this section works

Each module has its own playground: two private `kind` clusters, `west` and `east`, that run Kubernetes v1.35 and Cilium. Start it from the first page of the module and keep it running while you read, because every page has commands to try. Two clusters with Cilium need more memory than one, so stop other playgrounds first.

When a page teaches a skill you can be graded on, a lab comes right after it. A lab gives you a short task in two fresh clusters and checks your result. Each module ends with a summary and a short knowledge check. The section ends with a capstone lab that combines its skills.

## By the end of this section

You will be able to:

- connect two clusters with Cluster Mesh and check that the connection is healthy;
- make a Service global and prove that clients in both clusters reach the backends of both;
- admit the clients of one cluster only with a `CiliumNetworkPolicy`;
- keep traffic local with failover, and stop one cluster from sharing its backends;
- export a Service with the MCS-API and call it by its `clusterset.local` name.
