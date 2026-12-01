# Make A Service Global In Two Clusters — Solution

You solve this lab with one annotation on the Service `probe` in each cluster. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

Store both context names. The current context `kind-astro-ats-085-lab-040-01-01` is `west`, and `kind-astro-ats-085-lab-040-01-01-east` is `east`:

```sh
WEST=kind-astro-ats-085-lab-040-01-01
EAST=kind-astro-ats-085-lab-040-01-01-east
NS=starfleet-085-040-01-01
```

Check that the mesh is healthy and that the Services carry no annotation yet:

```sh
cilium clustermesh status --context "$WEST"
kubectl --context "$WEST" -n "$NS" get service probe bridge -o yaml | grep service.cilium.io
kubectl --context "$WEST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 10); do curl -s -m 1 http://probe; done' | sort | uniq -c
```

The `grep` prints nothing, and every answer is `probe from west`: the Service is local.

## Step 2: make probe global in both clusters (check `probe-global`)

A Service becomes global when it has the same name and namespace in every cluster and each copy carries `service.cilium.io/global: "true"`. Cilium then adds the backends of the other clusters to the local Service. One cluster alone is not enough: a cluster only shares the backends of a Service that it has marked global itself.

```sh
kubectl --context "$WEST" -n "$NS" annotate service probe service.cilium.io/global=true --overwrite
kubectl --context "$EAST" -n "$NS" annotate service probe service.cilium.io/global=true --overwrite
```

Do not annotate `bridge`.

## Step 3: test from both clusters (checks `west-sees-both`, `east-sees-both` and `bridge-stays-local`)

Wait a few seconds for the agents to read the new state, then call both Services from both clusters:

```sh
for c in "$WEST" "$EAST"; do
  kubectl --context "$c" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://probe; done' | sort | uniq -c
  kubectl --context "$c" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://bridge; done' | sort | uniq -c
done
```

Each `probe` test lists both `probe from west` and `probe from east`. Each `bridge` test lists only the cluster the request came from.

## Step 4: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> If only one cluster has the annotation, the Service does not merge: each cluster shares only the backends of a Service it has marked global.
>
> In YAML the value must be the string `"true"`, in quotes. Without quotes, YAML reads a boolean and the API server rejects the annotation.
>
> Do not annotate `bridge`. The task keeps it local, and the check fails as soon as another cluster answers for it.
