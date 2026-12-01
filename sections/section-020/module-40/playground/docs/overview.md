# Overview: Ingress With Cilium (Playground)

This is a playground, not a lab. It starts a fresh two-node kind cluster (Kubernetes v1.37.0) with Cilium 1.21.0-pre.4 as the network plugin. The Cilium Ingress controller and the Gateway API are on. There is no task, no `astrona submit` and no pass or fail.

The **Hubble UI** tab shows the service map and the flows of the cluster.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-020-04)"
```

## What is in the cluster

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployments and Services `scout-v1`, `scout-v2` | Two versions of one application |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |
| cluster | IngressClass `cilium` | Created by Cilium when the Ingress controller is on |
| cluster | CiliumLoadBalancerIPPool `starfleet-pool` | Addresses 192.168.250.200 to 192.168.250.220 |

## Practice tasks

- Create an Ingress with a default backend and read the Service that Cilium created for it.
- Add a host rule with two paths and send a request for each path, and one with another host.
- Create a self-signed certificate, add a `tls` section and send an HTTPS request with `curl --resolve`.
- Create a Gateway and an HTTPRoute that match the Ingress, and compare the two addresses.
