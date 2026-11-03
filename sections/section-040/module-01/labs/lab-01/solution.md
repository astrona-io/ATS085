---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Make A Service Global In Two Clusters: Solution

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-01-01)"
WEST=$(kubectl config current-context)
kubectl config get-contexts -o name
```

Pick the name of the second context from the list and store it:

```sh
EAST=<the-east-context>
```

## Step 1: Look at the start state

```sh
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
```

Every answer is `probe from west`. The Service is local.

## Step 2: Annotate the Service in both clusters

```sh
kubectl --context $WEST -n starfleet annotate svc probe service.cilium.io/global=true
kubectl --context $EAST -n starfleet annotate svc probe service.cilium.io/global=true
```

Both clusters need the annotation. The Service `bridge` gets none.

## Step 3: Check

```sh
for c in $WEST $EAST; do
  kubectl --context $c -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://probe; done' | sort | uniq -c
  kubectl --context $c -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://bridge; done' | sort | uniq -c
done
```

Each `probe` test shows both cluster names, and each `bridge` test shows only the local cluster. Allow a few seconds for the agents to read the new state, then repeat. Submit with `astrona submit -c sections/section-040/module-01/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-040-01-01`.

## Common pitfalls

> [!WARNING]
> If only one cluster has the annotation, the Service does not merge. The value must be `true`, in quotes in YAML. Do not annotate `bridge`, because the task keeps it local.
