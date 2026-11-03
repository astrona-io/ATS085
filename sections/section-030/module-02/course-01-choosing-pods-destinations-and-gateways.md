---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Choosing Pods, Destinations And Gateways

A policy is a filter in three dimensions: which Pods, which destinations and which gateway. This part shows how to narrow each dimension, and how to read the effect.

## Start from the wide policy

The playground has a policy that selects too much. Read it:

<!-- astrona:playground:renew -->

```sh
kubectl get ciliumegressgatewaypolicy starfleet-egress -o yaml
```

The selector has only the namespace label, so every Pod in `starfleet` matches. The destination `0.0.0.0/0` means every IPv4 address. Read what the agent on `...-worker2` made of it:

```sh
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=<worker2-node-name> -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

Both Pods have an entry. The gateway now carries the external traffic of every Pod in the namespace, including `decoy`, which should not use it. This is the typical mistake: the policy works, and it is too wide.

## Narrow the Pods

The `selectors` list holds entries, and a Pod is selected if it matches any entry. Each entry can have a `podSelector` for the labels of the Pod and a `namespaceSelector` for the labels of the namespace.

Use a label that says what the Pod is for, not what it is called. A label such as `egress: required` on the Pods that need the stable address keeps the policy stable when the Pod names change.

```yaml
selectors:
- podSelector:
    matchLabels:
      egress: required
      io.kubernetes.pod.namespace: starfleet
```

Use several entries when two groups of Pods use the same gateway and the same destinations:

```yaml
selectors:
- podSelector:
    matchLabels:
      app: shuttle
      io.kubernetes.pod.namespace: starfleet
- podSelector:
    matchLabels:
      app: dock
      io.kubernetes.pod.namespace: harbor
```

Always include the namespace label in a `podSelector`. Without it a Pod in any namespace with the same label is selected, including a Pod of another team.

## Narrow the destinations

`destinationCIDRs` lists the ranges that use the gateway. List the specific ranges that the external system uses, not `0.0.0.0/0`, unless the firewall really is the only way out.

The list `excludedCIDRs` removes ranges that lie inside a destination range. Use it to keep a part of a range on the normal path:

```yaml
destinationCIDRs:
- 198.51.100.0/24
excludedCIDRs:
- 198.51.100.0/28
```

Traffic to 198.51.100.0/28 leaves from the node of the Pod, and traffic to the rest of the /24 goes through the gateway. A typical use for a wide destination is the pair `0.0.0.0/0` with the ranges of the cluster, the node network and a monitoring system in `excludedCIDRs`, so that internal traffic does not take a detour.

## Choose the gateway

The `egressGateway.nodeSelector` picks the node by label. The policy uses one node: the one that matches. Plan for what happens when that node is not available, as the next part shows.

The source address comes from `interface` or `egressIP`:

- `interface` is simple. The address is the first IPv4 address of that interface. If the node gets a new address, the egress address changes with it.
- `egressIP` fixes the address. The address must be assigned to the gateway node. If it is a secondary address that you added to the interface, it stays the same even when you move the gateway role to another node, as long as the new node gets the same address.

Choose `egressIP` when an external firewall has a fixed list, and choose `interface` when you only need the traffic to leave from a certain node.

## Apply the narrow policy

Save this as `narrow.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: starfleet-egress
spec:
  selectors:
  - podSelector:
      matchLabels:
        egress: required
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - 198.51.100.0/24
  excludedCIDRs:
  - 198.51.100.0/28
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
```

Apply it and read the table again:

```sh
kubectl apply -f narrow.yaml
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
```

Now only `shuttle` has an entry, and its destination is the narrow range. The entry of `decoy` is gone, because the datapath removed it as soon as the policy no longer matched.

## What to remember

A policy filters Pods, destinations and the gateway. Narrow the Pods with a purpose label and the namespace label. Narrow the destinations with specific CIDRs, and use `excludedCIDRs` to remove ranges that lie inside them. Pick the gateway by label, and use `egressIP` when a firewall needs a fixed address. After every change, read the table of the agent.

## Common pitfalls

> [!WARNING]
> A policy that selects every Pod and every destination sends all external traffic through one node. An `excludedCIDRs` entry must lie inside a destination range to have an effect. Selecting by the Pod name or the namespace only makes the policy fragile.
