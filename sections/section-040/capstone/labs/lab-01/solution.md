---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Design The Traffic Between Two Clusters: Solution

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-cap-01)"
WEST=$(kubectl config current-context)
kubectl config get-contexts -o name
```

Pick the name of the second context from the list and store it:

```sh
EAST=<the-east-context>
```

## Step 1: Make all three Services global

Every Service needs the annotation in both clusters:

```sh
for c in $WEST $EAST; do
  for s in probe scout bridge; do
    kubectl --context $c -n starfleet annotate svc $s service.cilium.io/global=true
  done
done
```

## Step 2: Prefer local backends for scout in west

```sh
kubectl --context $WEST -n starfleet annotate svc scout service.cilium.io/affinity=local
```

## Step 3: Stop west from offering bridge

```sh
kubectl --context $WEST -n starfleet annotate svc bridge service.cilium.io/shared=false
```

## Step 4: Check

```sh
for c in $WEST $EAST; do
  for s in probe scout bridge; do
    echo "== $s from $c"
    kubectl --context $c -n starfleet exec shuttle -- sh -c "for i in \$(seq 1 30); do curl -s -m 3 http://$s; done" | sort | uniq -c
  done
done
```

From `west`, `probe` and `bridge` show both clusters and `scout` shows only `west`. From `east`, `probe` and `scout` show both clusters and `bridge` shows only `east`. Allow a few seconds for the agents to read the new state, then repeat. Submit with `astrona submit -c sections/section-040/capstone/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-040-cap-01`.

## Common pitfalls

> [!WARNING]
> A Service that has the annotation in only one cluster does not merge. Set affinity and `shared` only in `west`, because the task keeps `east` on the defaults. Do not scale the Deployments, because the checks need the Pods of both clusters.
