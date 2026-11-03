---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Layer 2 Announcements

A pool gives a Service an address, but a network that does not know the address will not deliver packets for it. On a flat Ethernet network, devices find the hardware address behind an IP address with ARP. This part explains how Cilium answers those requests for load balancer addresses, how it chooses one node as the owner, and what the feature needs.

## What the network needs

A client on the same Ethernet network as the nodes sends traffic to the address of the Service. Before it can send an Ethernet frame it must learn the hardware (MAC) address that belongs to the IP address. It broadcasts an ARP request: who has this IP address? A device answers with its MAC address, and the client sends the frames to that MAC address.

No node owns the load balancer address, so without help no device answers. L2 announcements give the answer. One Cilium agent replies to the ARP request with the MAC address of its own interface. The client then sends the traffic to that node, and the eBPF datapath on the node translates the address to a backend pod, which may be on another node.

```mermaid
sequenceDiagram
    participant C as client on the same network
    participant N as node that holds the lease
    participant P as backend pod
    C->>N: "ARP: who has 192.168.250.200"
    N-->>C: "ARP reply with the MAC of the node"
    C->>N: "request to 192.168.250.200"
    N->>P: "translate to a backend pod"
    P-->>C: "response"
```

The diagram shows two points. Only one node answers for an address. And the node that answers is not necessarily the node that runs the pod.

## Leader election with leases

Several nodes must not answer for the same address, or the client would receive conflicting replies. Cilium solves this with a Kubernetes `Lease` for each announced Service. The agents on the eligible nodes compete for the lease, and the holder answers the ARP requests. If the holder fails, the lease expires, another node takes it and announces the address. The new holder sends a gratuitous ARP so that clients update what they remember.

Each lease is a normal object in the namespace `kube-system`, with a name that starts with `cilium-l2announce-`. The holder field names the node.

## Enable the feature

L2 announcements need these settings:

- `l2announcements.enabled=true` turns the feature on.
- `kubeProxyReplacement=true`, because the datapath must handle the load balancer addresses.
- `externalIPs.enabled=true`, if you also announce external addresses of Services.
- A raised client rate limit: `k8sClientRateLimit.qps` and `k8sClientRateLimit.burst`. Every announced Service renews a lease again and again, and the default limit of 5 requests per second with a burst of 10 is quickly used up. The documentation estimates the needed rate as the number of announced Services divided by the lease renew deadline.

Check that the agent has the feature:

<!-- astrona:playground:renew -->

```sh
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep EnableL2Announcements
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep KubeProxyReplacement
```

Both values must be `true`. A node must also have a network device that Cilium manages. If the `devices` option is set, it must include the interface that you announce on.

## The announcement policy

Nothing is announced until a `CiliumL2AnnouncementPolicy` exists. The policy is cluster-scoped.

Save this as `l2-policy.yaml`:

```yaml
apiVersion: cilium.io/v2alpha1
kind: CiliumL2AnnouncementPolicy
metadata:
  name: starfleet-l2
spec:
  serviceSelector:
    matchLabels:
      pool: starfleet
  nodeSelector:
    matchExpressions:
    - key: node-role.kubernetes.io/control-plane
      operator: DoesNotExist
  interfaces:
  - ^eth[0-9]+
  loadBalancerIPs: true
```

Apply it, after the pool from the previous part exists:

```sh
kubectl apply -f l2-policy.yaml
```

The field `serviceSelector` chooses the Services; if you leave it out, every Service matches. The field `nodeSelector` chooses the nodes that may hold leases, and here it excludes control-plane nodes. The field `interfaces` is a list of regular expressions for the interface names. The fields `loadBalancerIPs` and `externalIPs` both default to `false`, so you must set at least one to `true`, or nothing is announced.

## Verify

Check the three layers in this order. First the policy:

```sh
kubectl get ciliuml2announcementpolicy
```

Then the lease:

```sh
kubectl -n kube-system get lease | grep cilium-l2announce
```

Each announced Service has a lease. The column `HOLDER` shows the node that answers. An empty result means that the policy does not match the Service, that no node matches the node selector, or that the agent could not reach the API server because of the rate limit. Last, ask the agent on the holder node what it announces:

```sh
kubectl -n kube-system exec pod/<agent-pod-on-the-holder-node> -- cilium-dbg shell -- db/show l2-announce
```

The address and the interface must appear in the output.

## Limits

A Service with `externalTrafficPolicy: Local` is not compatible with L2 announcements. The announcing node is chosen by the lease and not by where the pods run, so the local policy could drop the traffic. The feature also announces on a single node at a time, so one node carries all the traffic for one address. It is a way to make an address reachable and to fail over, and it is not a way to spread the load across nodes. For load spread across nodes, use a routing protocol.

## What to remember

An address from a pool is useful outside the cluster only when the network delivers it. On a flat network, a `CiliumL2AnnouncementPolicy` makes one node answer ARP requests for the address. The node is elected with a lease named `cilium-l2announce-` plus the Service, and it changes when the holder fails. The feature needs kube-proxy replacement, a raised client rate limit and at least one policy with `loadBalancerIPs` or `externalIPs` set.

## Common pitfalls

> [!WARNING]
> Without a policy nothing is announced, even if the pool works. A policy with both `loadBalancerIPs` and `externalIPs` left at `false` also announces nothing. A `nodeSelector` that matches no node gives no lease. Do not use `externalTrafficPolicy: Local` with this feature.
