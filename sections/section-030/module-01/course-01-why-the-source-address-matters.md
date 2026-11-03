---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Why The Source Address Matters

This part explains what address a Pod's traffic carries when it leaves the cluster, why that is a problem, and which settings Cilium needs to offer a fix.

## What leaves the cluster

A Pod has an address from the Pod network, for example 10.244.2.7. That range exists only inside the cluster, and the outside network does not know how to route replies to it. When a packet to an outside address leaves a node, the node rewrites the source address to its own address. This is masquerading, a form of SNAT. The reply returns to the node, and the node translates it back to the Pod.

Look at it in the playground. The client Pod sits on the node `...-worker2`:

<!-- astrona:playground:renew -->

```sh
kubectl get nodes -o wide
kubectl -n starfleet get pods -o wide
```

The Pod address is in 10.244.0.0/16, and the node address is in the network of the kind containers. Traffic from `shuttle` to a host outside the cluster would leave with the node address of `...-worker2`.

## Why that is a problem

Outside systems often allow connections only from a list of known addresses. A database, a payment provider or a partner API might accept only the address 203.0.113.10. With the default behaviour three things go wrong:

- The source address is the address of whichever node runs the Pod. If the Pod restarts on another node, the address changes and the connection is refused.
- Every Pod on the node shares the address. The firewall cannot tell a trusted workload from any other Pod on that node.
- Adding or replacing nodes changes the list of addresses that the firewall must allow.

A fixed list of node addresses is the usual workaround, but it grows with the cluster and gives access to every Pod. What you want is a small, stable set of addresses that only chosen Pods use.

## What an egress gateway does

An egress gateway is a node that sends traffic out on behalf of other nodes. Cilium forwards the packets of selected Pods to the gateway node. The gateway node rewrites the source address to its own egress address and sends the packet out. The firewall now sees the gateway address. If you place the gateway on a node with a fixed address, the address stays the same for as long as the policy points at that node.

```mermaid
flowchart LR
    P["Pod on worker2<br/>10.244.2.7"] -->|"forwarded by eBPF"| G["gateway node<br/>192.168.8.10"]
    G -->|"source address is the gateway address"| E["external system"]
    O["other Pod on worker2"] -->|"source address is worker2 address"| E
```

The diagram shows two paths. The selected Pod goes through the gateway. A Pod that the policy does not select leaves from its own node with the node address, as before.

## What the feature needs

The egress gateway is off by default. These settings turn it on in Helm:

```yaml
egressGateway:
  enabled: true
bpf:
  masquerade: true
kubeProxyReplacement: true
```

The settings have these jobs:

- `egressGateway.enabled=true` starts the feature in the agent and the operator.
- `bpf.masquerade=true` makes Cilium do the SNAT in eBPF, which the feature needs to apply the egress address.
- `kubeProxyReplacement=true` lets the datapath handle Service traffic, which the feature needs.

If you enable the feature on a running cluster, restart the Cilium agent DaemonSet and the operator Deployment so that they read the new settings. The playground starts with the settings already in place.

Check the agent:

```sh
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep -i EnableIPv4EgressGateway
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep -i EnableBPFMasquerade
```

Both values must be `true`.

## Constraints to know early

The documentation lists limits that decide whether you can use the feature:

- The identity allocation mode must be `crd`, which is the default.
- The feature is not compatible with Cluster Mesh or with `CiliumEndpointSlice`.
- If a policy selects a Pod but no node matches the gateway selector, the traffic of the Pod is dropped. It does not fall back to the node address.
- Each selected endpoint uses one gateway node. Cilium does not spread one Pod across several gateways.

These limits shape how you plan gateways. Keep a spare node in the selector, or accept that the traffic fails when the gateway is gone.

## Label the gateway node

A policy chooses gateway nodes by label, so the first step is to label the node. In the playground the setup did it for you. In your own cluster you run:

```sh
kubectl label node <node-name> egress-node=true
kubectl get nodes -l egress-node=true
```

The label name is only a convention. The policy in the next part uses the same label in its node selector.

## What to remember

A Pod's traffic leaves the cluster with the address of its node, and that address is shared and can change. An egress gateway sends the traffic of chosen Pods through a gateway node, so it leaves with that node's address. The feature needs `egressGateway.enabled`, `bpf.masquerade` and kube-proxy replacement. It needs a labelled gateway node, and when no gateway node matches, the traffic is dropped.

## Common pitfalls

> [!WARNING]
> Enabling the feature on a running cluster needs a restart of the agent and the operator. Without `bpf.masquerade` the egress address is not applied. A node label that no node carries leaves selected Pods without a gateway, and their traffic is dropped.
