# Failover, Affinity And Shared Services

A global Service spreads requests over the backends of every cluster. That is rarely what you want all the time. A client usually should use the backends in its own cluster, because they are closer and cheaper, and use the other cluster only when the local backends fail. Sometimes a cluster should use the backends of others without offering its own. Cilium has annotations for these cases.

Keep one sentence in mind: **affinity decides which backends a client prefers, and `shared` decides whether a cluster offers its backends to the others.** You will set both and watch how the answers change.

The module has four parts. The first part explains local and remote affinity and how failover works. The second part explains the `shared` annotation, the cache of remote state, and how to verify each setting. The third part shows how requests spread across clusters when no affinity is set. The fourth part checks the health of the mesh and reads symptoms back to causes.

## Learning objectives

After this module you can:

- Set `service.cilium.io/affinity` to `local`, `remote` or `none` and predict the effect.
- Explain how failover to the other cluster works with local affinity.
- Use `service.cilium.io/shared: "false"` to stop a cluster from offering its backends.
- Explain why remote state can stay in use after the remote cluster fails.
- Verify each setting with requests and with `cilium-dbg service list --clustermesh-affinity`.
- Predict how requests spread across clusters from the backend counts.
- Check the mesh with `cilium clustermesh status`, `cilium-dbg status` and real requests, and map a symptom to its cause.

## Before you start

You need the previous module: two connected clusters, the global annotation and the merge rule for Services with the same name and namespace.

Your playground has the same two clusters, `west` and `east`. This time the Services `probe`, `bridge` and `scout` are global in both.

| Cluster | Namespace | Objects |
| --- | --- | --- |
| `west` and `east` | `starfleet` | Global Services `probe`, `bridge` and `scout` with two Pods each, answering `<name> from <cluster>`, and a client Pod `shuttle` |

`kubectl` points at `west` with the context `kind-astro-ats-085-playground-040-02`, and `east` always has the context `kind-astro-ats-085-playground-040-02-east`. In the commands, `<west-context>` and `<east-context>` stand for these two names. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
