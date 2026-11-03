---
draft: true
exam_objectives:
- Implementing Cross Cluster Service Discovery and Load Balancing
---
# Allow Only One Cluster With A Network Policy: Solution

Connect to the `west` cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use. The `east` cluster is a second context; `kubectl config get-contexts` lists both.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-040-01-02)"
WEST=$(kubectl config current-context)
kubectl config get-contexts -o name
```

Pick the name of the second context from the list and store it:

```sh
EAST=<the-east-context>
```

## Step 1: Read the start state

```sh
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
kubectl --context $EAST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
```

Both clients receive answers from both clusters.

## Step 2: Write the policy

Save this as `cnp-probe-from-west.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: probe-from-west
  namespace: starfleet
spec:
  endpointSelector:
    matchLabels:
      app: probe
  ingress:
  - fromEndpoints:
    - matchLabels:
        app: shuttle
        io.cilium.k8s.policy.cluster: west
```

Apply it in both clusters, because each cluster enforces the policies for its own Pods:

```sh
kubectl --context $WEST apply -f cnp-probe-from-west.yaml
kubectl --context $EAST apply -f cnp-probe-from-west.yaml
```

## Step 3: Check

```sh
kubectl --context $WEST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
kubectl --context $EAST -n starfleet exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 3 http://probe; done' | sort | uniq -c
```

The client in `west` still receives both answers. The client in `east` receives nothing, because the connection times out. The policy needs a few seconds to take effect.

Submit with `astrona submit -c sections/section-040/module-01/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-040-01-02`.

## Common pitfalls

> [!WARNING]
> A policy in one cluster protects only the Pods of that cluster. Without the cluster label, the policy also allows the Pods with the same labels in every connected cluster. A denied request ends as a timeout, not as an error message.
