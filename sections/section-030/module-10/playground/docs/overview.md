# Overview: A Stable Source Address (Playground)

This is a playground, not a lab. It starts a fresh kind cluster (Kubernetes v1.37.0) with one control-plane node and two workers. Cilium 1.21.0-pre.4 runs with the egress gateway enabled. There is no task, no `astrona submit` and no pass or fail.

The **Hubble UI** tab shows the service map and the flows of the cluster.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-030-01)"
```

## What is in the cluster

| Object | What it is |
| --- | --- |
| Node `...-worker` | Labelled `egress-node=true` |
| Node `...-worker2` | Runs the Pods |
| Pod `starfleet/shuttle` | Labels `app=shuttle` and `egress=required` |
| Pod `starfleet/decoy` | Label `app=decoy` |

## Practice tasks

- Create a `CiliumEgressGatewayPolicy` for the Pods with the label `app=shuttle` in the namespace `starfleet` and the destination 198.51.100.0/24.
- Read `cilium-dbg bpf egress list` on the agent of `...-worker2` and find the entry of `shuttle`.
- Confirm that `decoy` has no entry.
- Change `interface` to an `egressIP` and read the table again.
