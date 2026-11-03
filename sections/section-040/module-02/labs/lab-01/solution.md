---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Prefer Local Backends And Stop Offering One Service: Solution

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-02-01)"
WEST=$(kubectl config current-context)
kubectl config get-contexts -o name
```

Pick the name of the second context from the list and store it:

```sh
EAST=<the-east-context>
```

## Step 1: Look at the start state

```sh
for s in scout bridge; do
  kubectl --context $WEST -n starfleet get svc $s -o jsonpath='{.metadata.name} {.metadata.annotations}{"\n"}'
done
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://scout; done' | sort | uniq -c
```

Both Services carry only the global annotation, and the answers come from both clusters.

## Step 2: Prefer local backends for scout

```sh
kubectl --context $WEST -n starfleet annotate svc scout service.cilium.io/affinity=local
```

## Step 3: Stop offering bridge

```sh
kubectl --context $WEST -n starfleet annotate svc bridge service.cilium.io/shared=false
```

## Step 4: Check

```sh
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://scout; done' | sort | uniq -c
kubectl --context $EAST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://bridge; done' | sort | uniq -c
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 30); do curl -s -m 3 http://bridge; done' | sort | uniq -c
```

The first test shows only `scout from west`. The second shows only `bridge from east`. The third shows both clusters. Allow a few seconds for the agents to read the change, then repeat. Submit with `astrona submit -c sections/section-040/module-02/labs/lab-01`, then remove the environment with `astrona destroy ats-085-lab-040-02-01`.

## Common pitfalls

> [!WARNING]
> Set the annotations on the Services in `west`, not in `east`. Do not remove `service.cilium.io/global`, and do not change `probe`. The value of `shared` must be `false`, in lower case.
