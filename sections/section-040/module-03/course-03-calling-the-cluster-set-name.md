---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Calling The Cluster Set Name

An imported Service is only useful if clients can reach it. This part resolves the `clusterset.local` name, sends requests from a client Pod and compares the result with the local name.

## Resolve the name

The client Pod `shuttle` asks the cluster DNS server (CoreDNS) for the name. CoreDNS answers names in the zone `clusterset.local` with the virtual address of the imported Service.

<!-- astrona:playground:renew -->

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- nslookup probe.starfleet.svc.clusterset.local
kubectl --context <west-context> -n starfleet exec shuttle -- nslookup probe.starfleet.svc.cluster.local
```

The two names resolve to two different addresses. The first is the address of the derived Service. The second is the address of the local Service. If the first name does not resolve, the CoreDNS configuration does not have the zone yet. Read the next section.

## The CoreDNS zone

CoreDNS needs a rule that forwards the zone `clusterset.local` to the Cilium implementation. With `clustermesh.mcsapi.corednsAutoConfigure.enabled=true`, Cilium edits the CoreDNS configuration itself. Without it, an administrator adds the rule. Check the configuration:

```sh
kubectl --context <west-context> -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}'
```

Look for the zone `clusterset.local` in the output.

## Send requests

Send twenty requests to each name from `west`:

```sh
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 3 http://probe.starfleet.svc.clusterset.local; done' | sort | uniq -c
kubectl --context <west-context> -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 3 http://probe.starfleet.svc.cluster.local; done' | sort | uniq -c
```

The first command shows `probe from west` and `probe from east`. The second shows only `probe from west`, because the local name never uses remote backends unless the Service is also global by annotation. A client therefore picks the scope with the name.

```mermaid
flowchart TB
    S["shuttle in west"] -->|"probe.starfleet.svc.cluster.local"| L["west probe Pods"]
    S -->|"probe.starfleet.svc.clusterset.local"| D["derived Service"]
    D --> L
    D --> R["east probe Pods"]
```

The diagram shows that the local name stays in the cluster and the cluster set name reaches both.

## What to remember

The `clusterset.local` name resolves to the virtual address of the imported Service, and it reaches the backends of every exporting cluster. The `cluster.local` name stays local. CoreDNS must have the zone, which Cilium can configure automatically. A client decides the scope by the name it calls.

## Common pitfalls

> [!WARNING]
> If the name does not resolve, check the CoreDNS configuration and the status of the `ServiceExport`. A Pod that uses a custom DNS configuration may not forward the zone. The test with `curl` needs a few seconds after the export before backends appear.
