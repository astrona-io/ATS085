# Allow Only One Cluster With A Network Policy — Solution

You solve this lab with one CiliumNetworkPolicy, applied in both clusters. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

Store both context names. The current context `kind-astro-ats-085-lab-040-01-02` is `west`, and `kind-astro-ats-085-lab-040-01-02-east` is `east`:

```sh
WEST=kind-astro-ats-085-lab-040-01-02
EAST=kind-astro-ats-085-lab-040-01-02-east
NS=starfleet-085-040-01-02
```

Check that no policy exists and that `shuttle` in `east` still reaches `probe`:

```sh
kubectl --context "$WEST" -n "$NS" get ciliumnetworkpolicy
kubectl --context "$EAST" -n "$NS" get ciliumnetworkpolicy
kubectl --context "$EAST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 1 http://probe; done' | sort | uniq -c
```

Both clusters report that no resources are found, and `shuttle` in `east` is answered by both clusters.

## Step 2: write the policy (check `policy-west`)

Cilium gives every pod an identity made of its labels. In a Cluster Mesh it adds the label `io.cilium.k8s.policy.cluster` with the name of the pod's cluster. A `fromEndpoints` entry that names both `app: shuttle` and this cluster label matches `shuttle` in `west` only, wherever the request lands.

Once the policy selects the `probe` pods for ingress, they accept only the traffic a rule allows. Requests from `shuttle` in `east` match no rule and are dropped.

Save this as `ciliumnetworkpolicy-probe-from-west.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: probe-from-west
  namespace: starfleet-085-040-01-02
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

Apply it in `west`:

```sh
kubectl --context "$WEST" apply -f ciliumnetworkpolicy-probe-from-west.yaml
```

## Step 3: apply the same policy in east (check `policy-east`)

A policy is enforced by the cluster where the receiving pod runs. A request from `shuttle` in `east` that goes to a `probe` pod in `east` never reaches `west`, so `east` needs the same policy:

```sh
kubectl --context "$EAST" apply -f ciliumnetworkpolicy-probe-from-west.yaml
```

## Step 4: test both clients (checks `west-client-allowed` and `east-client-denied`)

```sh
kubectl --context "$WEST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://probe; echo; done' | sort | uniq -c
kubectl --context "$EAST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 5); do curl -s -m 1 http://probe; echo; done' | sort | uniq -c
```

The first command lists both `probe from west` and `probe from east`. The second lists only empty lines: every request times out.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> A policy in `west` alone protects only the `probe` pods in `west`. `shuttle` in `east` is still answered by the `probe` pods in `east` until the same policy exists there.
>
> Without the label `io.cilium.k8s.policy.cluster: west`, the rule does not say which cluster `shuttle` must come from, and the policy checks reject it.
>
> Do not put `app: shuttle` and the cluster label in two separate `fromEndpoints` entries. Two entries are two alternatives: each would admit pods on its own.
