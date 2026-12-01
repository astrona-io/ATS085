# Overview: Addresses For Services (Playground)

This is a playground, not a lab. It starts a fresh two-node kind cluster (Kubernetes v1.37.0) with Cilium 1.21.0-pre.4 and L2 announcements on. There is no task, no `astrona submit` and no pass or fail.

The **Hubble UI** tab shows the service map and the flows of the cluster.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-020-02)"
```

## What is in the cluster

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployment and Service `bridge` | A `LoadBalancer` Service with the label `pool: starfleet`; the address is pending |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |

## Practice tasks

- Create a pool for the range 192.168.250.200 to 192.168.250.220 and watch the Service receive an address.
- Read the `io.cilium/lb-ipam-request-satisfied` condition. Change the pool selector so that it no longer matches and read the reason.
- Create a `CiliumL2AnnouncementPolicy` and find the lease and its holder.
- Request a specific address with the annotation `lbipam.cilium.io/ips`.
