---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Network Policy Alongside The Egress Policy

An egress gateway policy chooses the path and the source address of traffic. It does not decide whether the traffic is allowed. A Pod can send traffic through a gateway to a destination that you wanted to block, because the egress policy does not check permission. This part shows how a Cilium network policy and an egress gateway policy work together, and which one answers which question.

## Two policies, two questions

A `CiliumEgressGatewayPolicy` answers the question "which gateway and source address does this traffic use". A `CiliumNetworkPolicy` or a Kubernetes `NetworkPolicy` answers the question "may this Pod connect to this destination at all". The network policy is enforced on the node of the source Pod, before the traffic is forwarded to the gateway. If the network policy drops the traffic, the egress policy never sees it.

This order is useful. You can leave egress open by default and use the gateway policy for the address, or you can lock egress down with a network policy and allow only the approved destinations, while the gateway policy gives those allowed connections a stable address.

## Allow only the approved destination

In the playground no policy exists. Create a network policy for `shuttle` that allows traffic only to the partner network `198.51.100.0/24` and to DNS. Once a Pod has an egress policy, any traffic that the policy does not allow is denied.

Save this as `cnp-shuttle-egress.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: shuttle-egress
  namespace: starfleet
spec:
  endpointSelector:
    matchLabels:
      app: shuttle
  egress:
  - toCIDR:
    - 198.51.100.0/24
  - toEndpoints:
    - matchLabels:
        io.kubernetes.pod.namespace: kube-system
        k8s-app: kube-dns
    toPorts:
    - ports:
      - port: "53"
        protocol: ANY
```

Apply it:

<!-- astrona:playground:renew -->

```sh
kubectl apply -f cnp-shuttle-egress.yaml
```

The first rule allows the partner network. The second rule allows DNS queries to the cluster DNS Pods. Without the DNS rule the Pod cannot resolve names. Then check the policy and the state of the Pod endpoint:

```sh
kubectl -n starfleet get cnp shuttle-egress
kubectl -n starfleet exec shuttle -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' http://203.0.113.10/
```

The request goes to an address that no rule allows, so it must fail. The status code `000` and a timeout show that the connection did not complete. The decoy Pod has no network policy and is not affected.

## Add the gateway policy for the allowed destination

Now add the gateway policy for the same Pod and destination. Save this as `egress-policy-partner.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: shuttle-partner
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - 198.51.100.0/24
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
```

Apply it:

```sh
kubectl apply -f egress-policy-partner.yaml
```

Now the two policies fit together: the network policy allows exactly the partner network, and the gateway policy gives that traffic the gateway address. Each policy uses the same CIDR, so a future change of the partner network needs two edits.

```mermaid
flowchart LR
    P["shuttle"] -->|"network policy: allowed?"| G["gateway policy: which gateway?"]
    G -->|"source address of gateway"| E["partner network"]
```

The diagram shows the order: the network policy decides first, and the gateway policy decides the path of allowed traffic.

## Names instead of addresses

The network policy can allow a destination by name with `toFQDNs`, and Cilium learns the addresses from DNS answers. The egress gateway policy only knows CIDRs, so it cannot select a destination by name. If a service name resolves to changing addresses, the usual approach is to allow the name in the network policy and to give the gateway policy the larger network of the provider. This sends more traffic through the gateway than the single service, which is acceptable only when the network belongs to the provider.

## What to remember

The network policy decides whether a connection is allowed, and the egress gateway policy decides the gateway and source address of allowed traffic. Cilium enforces the network policy on the source node first, so a dropped connection never reaches the gateway. A good setup uses both: deny by default, allow the approved destination, and give it a stable address. The gateway policy cannot use names, so name-based rules stay in the network policy.

## Common pitfalls

> [!WARNING]
> A gateway policy without a network policy sends every allowed destination through the gateway but blocks nothing. A network policy that forgets DNS breaks name resolution for the Pod. Treat the CIDR in the two policies as one fact, and change both together.
