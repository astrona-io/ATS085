# Prefer Local Backends And Stop Offering One Service — Solution

You solve this lab with two annotations on Services in `west`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

Store both context names. The current context `kind-astro-ats-085-lab-040-02-01` is `west`, and `kind-astro-ats-085-lab-040-02-01-east` is `east`:

```sh
WEST=kind-astro-ats-085-lab-040-02-01
EAST=kind-astro-ats-085-lab-040-02-01-east
NS=starfleet-085-040-02-01
```

List the Cilium annotations of the Services in both clusters:

```sh
for c in "$WEST" "$EAST"; do
  kubectl --context "$c" -n "$NS" get service probe bridge scout \
    -o custom-columns='NAME:.metadata.name,ANNOTATIONS:.metadata.annotations'
done
```

Every Service has `service.cilium.io/global: true` and nothing else.

## Step 2: prefer local backends for scout (check `scout-prefers-local`)

The annotation `service.cilium.io/affinity` changes which backends a global Service uses. With `local`, a cluster sends requests to its own backends while it has healthy ones, and uses the backends of the other clusters only when none remain. That is the failover the task asks for. The annotation acts only in the cluster that has it, so `east` keeps the default.

```sh
kubectl --context "$WEST" -n "$NS" annotate service scout service.cilium.io/affinity=local --overwrite
```

## Step 3: stop sharing bridge from west (check `bridge-not-shared`)

`service.cilium.io/shared: "false"` keeps a global Service from offering its local backends to the other clusters. `east` then sees only its own `bridge` backends.

```sh
kubectl --context "$WEST" -n "$NS" annotate service bridge service.cilium.io/shared=false --overwrite
```

## Step 4: test from both clusters (checks `west-bridge-both` and `others-unchanged`)

`shared` works in one direction only. `west` still receives the backends that `east` shares, so `shuttle` in `west` keeps using both clusters:

```sh
kubectl --context "$WEST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://scout; done' | sort | uniq -c
kubectl --context "$WEST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://bridge; done' | sort | uniq -c
kubectl --context "$EAST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://bridge; done' | sort | uniq -c
```

The first command lists only `scout from west`. The second lists both `bridge from west` and `bridge from east`. The third lists only `bridge from east`. Run the annotation listing from Step 1 again: `probe` and the Services in `east` still have only the global annotation.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Do not remove `service.cilium.io/global` to keep `bridge` away from `east`. A Service that is not global stops using the backends of `east` too, and the `west` client loses half of `bridge`.
>
> Annotate only the Services in `west`. Setting `shared: "false"` on `bridge` in `east` as well would also hide the `east` backends from `west`.
>
> Use `affinity=local`, not `affinity=remote`. `remote` sends `west` clients to `east` first.
