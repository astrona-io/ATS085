---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Export A Service With The MCS-API: Solution

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-03-01)"
WEST=$(kubectl config current-context)
kubectl config get-contexts -o name
```

Pick the name of the second context from the list and store it:

```sh
EAST=<the-east-context>
```

## Step 1: Look at the start state

```sh
kubectl --context $WEST -n starfleet get serviceexports,serviceimports
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
```

No export or import exists. Every answer is `probe from west`.

## Step 2: Export the Service in both clusters

Save this as `serviceexport-probe.yaml`:

```yaml
apiVersion: multicluster.x-k8s.io/v1alpha1
kind: ServiceExport
metadata:
  name: probe
  namespace: starfleet
```

Apply it in both clusters:

```sh
kubectl --context $WEST apply -f serviceexport-probe.yaml
kubectl --context $EAST apply -f serviceexport-probe.yaml
```

## Step 3: Check

```sh
kubectl --context $WEST -n starfleet get serviceimport probe
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 3 http://probe.starfleet.svc.clusterset.local; done' | sort | uniq -c
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 3 http://probe.starfleet.svc.cluster.local; done' | sort | uniq -c
```

The `ServiceImport` exists, the first test shows both answers and the second shows only `probe from west`. The import needs some seconds to appear. Submit with `astrona submit -c sections/section-040/module-03/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-040-03-01`.

## Common pitfalls

> [!WARNING]
> A `ServiceExport` in only one cluster leaves the set with one exporter. The name must match the Service and the namespace. The `cluster.local` name never uses remote backends unless the Service is global by annotation.
