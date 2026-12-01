# Overview: Exposing A Gateway With Cilium (Playground)

This is a playground, not a lab. It starts a fresh two-node kind cluster (Kubernetes v1.37.0) with Cilium 1.21.0-pre.4 as the network plugin and the Gateway API on. There is no task, no `astrona submit` and no pass or fail.

The **Hubble UI** tab shows the service map and the flows of the cluster.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-020-01)"
```

## What is in the cluster

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployments and Services `scout-v1`, `scout-v2` | Two versions of one application |
| `starfleet` | Gateway `starfleet-gateway` | A listener on port 80 |
| `starfleet` | HTTPRoute `scout-route` | Sends every request to `scout-v1` |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |
| cluster | CiliumLoadBalancerIPPool `starfleet-pool` | Addresses 192.168.250.200 to 192.168.250.220 |

## Practice tasks

- Read the gateway status, the `LoadBalancer` Service and the `CiliumEnvoyConfig` that Cilium created for it.
- Give the gateway the fixed address `192.168.250.210` with `spec.addresses`, and check `status.addresses` and the Service.
- Add the annotation `io.cilium/lb-ipam-ips: "192.168.250.205"` under `spec.infrastructure.annotations` and see which address wins. Remove it again.
- Ask for an address outside the pool and read the gateway and Service conditions.
- Create a second pool that serves only the namespace `outpost`, a gateway in `outpost`, and check which pool its address comes from.
