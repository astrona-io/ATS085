# Overview: Selecting Pods, Destinations And Gateways (Playground)

This is a playground, not a lab. It starts a fresh kind cluster (Kubernetes v1.37.0) with Cilium 1.21.0-pre.4 and the egress gateway enabled. There is no task, no `astrona submit` and no pass or fail.

The **Hubble UI** tab shows the service map and the flows of the cluster.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-030-02)"
```

## What is in the cluster

| Object | What it is |
| --- | --- |
| Node `...-worker` | Labelled `egress-node=true` |
| Node `...-worker2` | Runs the Pods |
| Pod `starfleet/shuttle` | Labels `app=shuttle` and `egress=required` |
| Pod `starfleet/decoy` | Label `app=decoy` |
| Policy `starfleet-egress` | Wide: every Pod in `starfleet`, destination `0.0.0.0/0` |

## Practice tasks

- Read the egress table on the agent of `...-worker2` and see that both Pods have an entry.
- Narrow the policy to the label `egress=required` and the destination 198.51.100.0/24, and read the table again.
- Add an `excludedCIDRs` entry and read the policy back.
- Remove the label `egress-node` from the gateway node, wait, read the table, and add the label again.
