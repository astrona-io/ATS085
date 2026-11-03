---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Names And Namespaces Across Clusters

A global Service has one name, such as `probe.starfleet.svc.cluster.local`, in every cluster. A client does not look for the backends of another cluster. It looks up the name in its own cluster, and Cilium adds the remote backends when it forwards the traffic. This part explains where the name is resolved, what must exist in each cluster, and what happens when it does not.

## Who answers the name

Cluster DNS (CoreDNS) is a local component. It answers queries for Services of its own cluster only. When `shuttle` in `west` asks for `probe.starfleet`, CoreDNS in `west` returns the ClusterIP of the Service `probe` in `west`. A ClusterIP is the virtual address of a Service inside one cluster.

Cilium then handles the connection. It replaces the ClusterIP with the address of a backend. For a global Service, the list of backends includes the Pods of the remote cluster that the mesh synchronised. The client never sees the remote address, and it never talks to the DNS server of the other cluster.

Check the name resolution from the playground.

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- nslookup probe.starfleet.svc.cluster.local
kubectl --context <west-context> -n starfleet get svc probe
```

The address in the answer equals the `CLUSTER-IP` of the Service in `west`. It is not an address of `east`.

## What must exist in each cluster

For a global Service, Cilium matches Services by name and namespace. The Service object must exist in every cluster that should send or receive traffic for it. These rules follow:

- A cluster that offers backends needs the Service with the global annotation, and Pods that its selector matches.
- A cluster that only consumes the Service still needs the Service object, because clients need a ClusterIP to connect to. The object can have no matching Pods there.
- The namespace must exist in every cluster, with the same name. A Service in a different namespace is a different Service.

Test the second rule. Delete the Service in `east` and look at the effect:

```sh
kubectl --context <east-context> -n starfleet get svc probe -o yaml > svc-probe-east.yaml
kubectl --context <east-context> -n starfleet delete svc probe
kubectl --context <east-context> -n starfleet exec shuttle -- nslookup probe.starfleet.svc.cluster.local
```

The lookup fails with a message such as `NXDOMAIN`, because CoreDNS in `east` has no Service of that name. The remote cluster still has the backends, but the local client has no name to use. Create the Service again with the saved file. The file also contains fields that the API server sets, so remove the lines `uid`, `resourceVersion`, `creationTimestamp` and the `clusterIP` fields from it before you apply it:

```sh
kubectl --context <east-context> apply -f svc-probe-east.yaml
```

## Same name, different definition

When both clusters define the Service, the definitions must agree on the ports. Cilium merges the backends of all clusters under the local definition. If a port number or name differs, the merged Service may have no backend for that port. Keep the `ports` section of a global Service the same in every cluster. The `selector` and the target port may differ, because each cluster finds its own Pods.

The annotation `service.cilium.io/global` must also be present in the clusters that should take part. A Service without it stays local in that cluster, as the next check shows:

```sh
kubectl --context <west-context> -n kube-system exec ds/cilium -- cilium-dbg service list | grep -c .
kubectl --context <west-context> -n starfleet get svc probe -o jsonpath='{.metadata.annotations}{"\n"}'
```

## Names of clusters in Pod and Service addresses

Cilium does not give a global Service an extra DNS name for each cluster. A client that must reach one specific cluster uses a Service that exists only there, with a different name such as `probe-east`, or uses a different mechanism. The Multicluster Services API, a Kubernetes standard, defines per-cluster naming differently, and Cilium can support it separately.

```mermaid
flowchart TB
    C["shuttle in west"] -->|"1 DNS: probe"| D["CoreDNS in west"]
    D -->|"ClusterIP of west"| C
    C -->|"2 connect to ClusterIP"| A["Cilium datapath"]
    A -->|"backend in west or east"| B["probe Pod"]
```

The diagram shows two steps: the name is resolved locally, and the datapath picks a backend from the merged list.

## What to remember

DNS stays local: CoreDNS of each cluster returns the local ClusterIP of the Service. Cilium replaces that ClusterIP with a backend from all clusters when the Service is global. Every cluster that takes part needs the namespace and the Service object with the same name and ports. A missing Service in one cluster makes the name fail there even if remote backends exist. A cluster that needs one fixed remote cluster uses a separate Service name for it.

## Common pitfalls

> [!WARNING]
> Deleting the Service in a consuming cluster removes the name there. Different port definitions in two clusters leave the merged Service without a usable port. The ClusterIP of a Service differs between clusters, so never copy a ClusterIP between them.
