# Gateway Addresses And The Generated Service

Clients, DNS records and firewall rules all point at an address. If the gateway's address changes every time someone recreates it, all of them break. This part shows where a Cilium gateway gets its address, how you choose a fixed one, and how you read which address the gateway really has.

## Where the address comes from

Cilium creates a Service of type `LoadBalancer` for each gateway. On a cluster without a cloud provider, Cilium load balancer IP address management (LB IPAM) gives that Service its address. LB IPAM takes addresses from `CiliumLoadBalancerIPPool` objects:

```yaml
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: starfleet-pool
spec:
  blocks:
  - start: 192.168.250.200
    stop: 192.168.250.220
```

A pool is cluster-wide. It holds one or more blocks, each written either as a range (`start` and `stop`) or as a prefix (`cidr: 192.168.250.210/32`). Each item in `blocks` is one block, so `start` and `stop` belong in the same item. A pool with `disabled: true` stops giving out new addresses, but Services keep the ones they already have.

A pool without a `serviceSelector` serves every Service. With a selector, it serves only the Services that match. The selector matches Service labels, and two special keys match other facts about the Service: `io.kubernetes.service.namespace` matches its namespace, and `io.kubernetes.service.name` matches its name.

```yaml
spec:
  serviceSelector:
    matchLabels:
      io.kubernetes.service.namespace: outpost
```

This pool serves only Services in the namespace `outpost`. That is how you keep the addresses of two teams apart: each team's gateway draws from its own pool, and one team cannot use up the addresses of the other.

If you ask for nothing, LB IPAM gives the gateway's Service any free address from a pool that serves it. That address is stable while the gateway exists, but a new gateway can receive a different one.

## Choosing a fixed address with spec.addresses

The Gateway API has a field for this. `spec.addresses` lists the addresses that the gateway should use:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: starfleet-gateway
  namespace: starfleet
spec:
  gatewayClassName: cilium
  addresses:
  - type: IPAddress
    value: 192.168.250.210
  listeners:
  - name: http
    protocol: HTTP
    port: 80
```

Cilium supports only the type `IPAddress`, and the feature works through LB IPAM. Cilium passes the address on as a request for the generated Service, and LB IPAM must find it in a pool. The pool's service selector still applies. If no enabled pool both holds the address and serves the Service, LB IPAM cannot meet the request, and the gateway does not get that address.

The diagram follows the request.

![Diagram: the Gateway asks for 192.168.250.210, the Cilium operator passes the request to the generated LoadBalancer Service, LB IPAM takes the address from a pool that serves the Service, and the address appears in the Service status and in the Gateway status.addresses. An io.cilium/lb-ipam-ips annotation in spec.infrastructure wins over spec.addresses.](images/gateway-address-flow.svg)

## The older annotation wins

Before Cilium supported `spec.addresses`, the way to ask for an address was the annotation `io.cilium/lb-ipam-ips` in `spec.infrastructure.annotations`. Cilium passes infrastructure annotations on to the generated Service, where LB IPAM reads them.

```yaml
spec:
  infrastructure:
    annotations:
      io.cilium/lb-ipam-ips: "192.168.250.200"
  addresses:            # ignored while the annotation is set
  - type: IPAddress
    value: 192.168.250.210
```

When the annotation is present, Cilium ignores `spec.addresses`. This matters when you take over an older gateway: if you only add `spec.addresses`, nothing changes, because the annotation still decides. Remove the annotation and set `spec.addresses` instead. The Cilium documentation says the annotation will be deprecated in a future release, and that Cilium will then log a warning and put a warning condition on the gateway.

For a plain Service of type `LoadBalancer`, which is not created by a gateway, you ask for an address with the Service annotation `lbipam.cilium.io/ips`. The next module covers plain Services.

## Reading which address a gateway has

Three places show the address. They must agree.

```sh
kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.spec.addresses}{"\n"}{.status.addresses}{"\n"}'
kubectl -n starfleet get service -o wide
kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

- `spec.addresses` is what you asked for.
- The `EXTERNAL-IP` column of the generated `LoadBalancer` Service is what LB IPAM gave.
- `status.addresses` of the gateway is what Cilium reports back. A gateway whose address is set and whose configuration reached the proxy is `Programmed`.

When the address is missing, look at the conditions of the generated Service. LB IPAM writes a condition of type `io.cilium/lb-ipam-request-satisfied` there, and its reason and message say why the request failed, for example that no enabled pool matches the Service:

```sh
kubectl -n starfleet get service -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{range .status.conditions[*]}  {.type}={.status} {.reason}: {.message}{"\n"}{end}{end}'
```

## Reaching the address

Inside the cluster, Cilium's eBPF datapath answers for every load balancer address, so any pod can reach the gateway. Outside the cluster, other machines must also learn where the address lives. Cilium can announce it with ARP on the local network (L2 announcements) or with BGP to a router. The next modules teach both. A gateway address that works from a pod but not from your laptop usually means that nobody announces it.

## Try it

Move the playground gateway to a fixed address. `192.168.250.210` is inside `starfleet-pool`.

```sh
kubectl -n starfleet patch gateway starfleet-gateway --type merge -p '{"spec":{"addresses":[{"type":"IPAddress","value":"192.168.250.210"}]}}'
kubectl -n starfleet wait --for=condition=Programmed gateway/starfleet-gateway --timeout=60s
kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}{"\n"}'
kubectl -n starfleet exec shuttle -- curl -s -m 5 http://192.168.250.210/
```

The gateway reports `192.168.250.210`, and the request returns `scout v1`. Now ask for an address outside every pool, such as `192.168.250.240`, and read the gateway conditions and the Service conditions again to see how the failure is reported.

## Common pitfalls

> [!WARNING]
> A fixed address must sit in an enabled pool whose selector serves the gateway's Service. If the gateway still carries `io.cilium/lb-ipam-ips` in `spec.infrastructure.annotations`, `spec.addresses` is ignored. Do not put the address on the generated Service by hand: the operator owns that Service. Do not use the first or last address of a `cidr` block, which are the network and broadcast addresses of that range.
