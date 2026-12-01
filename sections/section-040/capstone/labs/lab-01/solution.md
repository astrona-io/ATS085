# Design The Traffic Between Two Clusters — Solution

You solve this lab with Service annotations in both clusters: `global` on every Service, and two settings that only `west` carries. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

Store both context names. The current context `kind-astro-ats-085-lab-040-cap-01` is `west`, and `kind-astro-ats-085-lab-040-cap-01-east` is `east`:

```sh
WEST=kind-astro-ats-085-lab-040-cap-01
EAST=kind-astro-ats-085-lab-040-cap-01-east
NS=starfleet-085-040-cap-01
```

Check that the mesh is healthy and that no Service has a Cilium annotation:

```sh
cilium clustermesh status --context "$WEST"
for c in "$WEST" "$EAST"; do
  kubectl --context "$c" -n "$NS" get service probe scout bridge \
    -o custom-columns='NAME:.metadata.name,ANNOTATIONS:.metadata.annotations'
done
```

The annotations column shows `<none>` for every Service.

## Step 2: make probe global in both clusters (check `probe-global`)

A Service becomes global when every cluster marks its copy with `service.cilium.io/global: "true"`. Without further annotations, each cluster balances over all backends of all clusters.

```sh
kubectl --context "$WEST" -n "$NS" annotate service probe service.cilium.io/global=true --overwrite
kubectl --context "$EAST" -n "$NS" annotate service probe service.cilium.io/global=true --overwrite
```

## Step 3: make scout global and prefer local backends in west (check `scout-local-in-west`)

`service.cilium.io/affinity: local` acts only in the cluster that has it. In `west`, requests go to `west` backends while any are healthy, and fail over to `east` when none remain. `east` has no affinity, so it keeps the default balancing.

```sh
kubectl --context "$WEST" -n "$NS" annotate service scout service.cilium.io/global=true --overwrite
kubectl --context "$EAST" -n "$NS" annotate service scout service.cilium.io/global=true --overwrite
kubectl --context "$WEST" -n "$NS" annotate service scout service.cilium.io/affinity=local --overwrite
```

## Step 4: make bridge global and keep west's backends at home (check `bridge-kept-in-west`)

`service.cilium.io/shared: "false"` stops `west` from offering its `bridge` backends to the other clusters. It does not stop `west` from using the backends that `east` shares.

```sh
kubectl --context "$WEST" -n "$NS" annotate service bridge service.cilium.io/global=true --overwrite
kubectl --context "$EAST" -n "$NS" annotate service bridge service.cilium.io/global=true --overwrite
kubectl --context "$WEST" -n "$NS" annotate service bridge service.cilium.io/shared=false --overwrite
```

## Step 5: test both views (checks `west-view` and `east-view`)

Wait a few seconds for the agents to read the new state, then call every Service from both clusters:

```sh
for c in "$WEST" "$EAST"; do
  for s in probe scout bridge; do
    echo "== $s"
    kubectl --context "$c" -n "$NS" exec shuttle -- sh -c "for i in \$(seq 1 20); do curl -s -m 1 http://$s; done" | sort | uniq -c
  done
done
```

From `west`: `probe` and `bridge` list both clusters, and `scout` lists only `scout from west`. From `east`: `probe` and `scout` list both clusters, and `bridge` lists only `bridge from east`.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Every Service needs `global` in both clusters. A cluster shares the backends of a Service only when it marks that Service global itself.
>
> Put `affinity` and `shared` on the `west` copies only. `affinity: local` on `scout` in `east` would keep `east` clients on `east` backends, and `shared: "false"` on `bridge` in `east` would hide the `east` backends from `west`.
>
> Do not remove `global` from `bridge` to keep it away from `east`. `west` would then lose the `east` backends too.
