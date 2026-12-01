# Connecting Clusters And Discovering Global Services

A Service lives in one cluster. Its name resolves to a virtual address in that cluster, and its backends are Pods of that cluster. When an application runs in two clusters, for example in two regions, a client in one cluster cannot use the Pods of the other without extra work. Cilium Cluster Mesh joins the clusters so that a Service with the same name in both clusters becomes one global Service with backends in both.

Keep one sentence in mind: **a global Service is the Services with the same name and namespace in several clusters, merged, once each cluster marks it as global.** You will connect two clusters, mark a Service as global in both and watch one client receive answers from both clusters.

The module has four parts. The first part explains what Cluster Mesh needs, how the clusters are connected and what the connection gives you. The second part explains global Services: the annotation, the merge rule and how to verify the result. The third part writes network policy that allows or denies clusters by the cluster label. The fourth part explains how names and namespaces work across clusters.

## Learning objectives

After this module you can:

- Name the requirements for connecting two clusters with Cluster Mesh.
- Explain what `clustermesh enable` and `clustermesh connect` do.
- Mark a Service as global and explain why both clusters need the annotation.
- Verify the merged backends by sending requests and reading the replies.
- Explain why a Service without the annotation stays local.
- Allow or deny a cluster in a network policy with the label `io.cilium.k8s.policy.cluster`.
- Explain why DNS stays local and why every cluster needs the namespace and the Service.

## Before you start

You need to know what a Service, a namespace and a Pod CIDR are. A Pod CIDR is the address range from which a cluster gives addresses to Pods. You need the `cilium` command-line tool installed, as the intro explains.

Your playground has two single-node kind clusters running Kubernetes 1.37. Their names are `west` and `east`. Cilium 1.21.0-pre.4 runs in both, and Cluster Mesh connects them. Your `kubectl` context `kind-astro-ats-085-playground-040-01` points at `west`, and `east` always has the context `kind-astro-ats-085-playground-040-01-east`. In the commands of this module, `<west-context>` and `<east-context>` stand for these two names.

| Cluster | Namespace | Objects |
| --- | --- | --- |
| `west` and `east` | `starfleet` | Services `probe`, `bridge` and `scout` that answer `<name> from <cluster>`; a client Pod `shuttle` |

None of the Services is global yet. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
