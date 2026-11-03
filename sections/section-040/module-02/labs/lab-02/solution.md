---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Find Why Global Services Do Not Merge: Solution

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-02-02)"
WEST=$(kubectl config current-context)
kubectl config get-contexts -o name
```

Pick the name of the second context from the list and store it:

```sh
EAST=<the-east-context>
```

## Step 1: Check the mesh

```sh
cilium clustermesh status --context $WEST
```

The status is healthy, so the connection is not the cause.

## Step 2: Compare the annotations

```sh
for service in probe scout bridge; do
  for context in $WEST $EAST; do
    echo "$service in $context:"
    kubectl --context $context -n starfleet get svc $service -o jsonpath='{.metadata.annotations}'
    echo
  done
done
```

`scout` has the key `service.cilium.io/global` in `west` only. The Service `bridge` in `east` has the key `service.cilium.io/globl`, which is a spelling error that Cilium ignores.

## Step 3: Fix the annotations

```sh
kubectl --context $EAST -n starfleet annotate svc scout service.cilium.io/global=true
kubectl --context $EAST -n starfleet annotate svc bridge service.cilium.io/globl- service.cilium.io/global=true
```

## Step 4: Check

```sh
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 3 http://scout; done' | sort | uniq -c
kubectl --context $EAST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 3 http://bridge; done' | sort | uniq -c
```

Both commands show answers from both clusters. The agents need a few seconds to merge the backends.

Submit with `astrona submit -c sections/section-040/module-02/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-040-02-02`.

## Common pitfalls

> [!WARNING]
> Both clusters must carry the exact key and the value `true`. A misspelled key is not an error: Cilium treats the Service as local. A healthy `cilium clustermesh status` does not prove that a Service is merged.
