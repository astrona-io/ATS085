---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Summary

Cluster Mesh lets the clusters read each other's state, and a global Service puts the backends of several clusters behind one Service name.

## What you learned

Clusters in a mesh need a unique name and ID, Pod CIDRs that do not overlap, a shared CA and the same datapath mode. Each cluster runs a `clustermesh-apiserver` that publishes its state. `cilium clustermesh enable` deploys it, and `cilium clustermesh connect` exchanges the connection details in both directions.

A Service becomes global with the annotation `service.cilium.io/global: "true"` in every cluster that takes part. Cilium merges Services with the same name and namespace, and shares their backends but not the Service object. The client keeps using its local Service name, and the datapath chooses among local and remote backends. A Service without the annotation stays local.

An identity in Cluster Mesh includes the cluster name in the label `io.cilium.k8s.policy.cluster`. A policy matches on that label to allow one cluster and deny the others. Each cluster enforces only the policies that it has, so a global Service needs a matching policy in every cluster that runs backends. DNS stays local: CoreDNS of each cluster returns the local ClusterIP, and Cilium replaces it with a backend from all clusters when the Service is global.

- Both clusters must carry the annotation.
- Name and namespace must match.
- Check with `cilium-dbg service list` and repeated requests.
- A connected mesh with no global Service moves no Service traffic.
- Without the cluster label, a policy matches Pods of every cluster.
- A missing Service object in one cluster makes the name fail there, even if remote backends exist.

<!-- astrona:playground:destroy -->
