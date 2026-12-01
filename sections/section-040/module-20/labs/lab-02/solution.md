# Find Why Global Services Do Not Merge — Solution

You solve this lab by comparing the Service annotations of both clusters and fixing the two that differ. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

Store both context names. The current context `kind-astro-ats-085-lab-040-02-02` is `west`, and `kind-astro-ats-085-lab-040-02-02-east` is `east`:

```sh
WEST=kind-astro-ats-085-lab-040-02-02
EAST=kind-astro-ats-085-lab-040-02-02-east
NS=starfleet-085-040-02-02
```

The mesh is healthy, so look at the Services themselves. Print the annotations of each Service in both clusters:

```sh
for c in "$WEST" "$EAST"; do
  kubectl --context "$c" -n "$NS" get service probe scout bridge \
    -o custom-columns='NAME:.metadata.name,ANNOTATIONS:.metadata.annotations'
done
```

In `west` all three Services have `service.cilium.io/global: true`. In `east`, `scout` has no annotation, and `bridge` has `service.cilium.io/globl: true`. Cilium does not know the key `globl`, so it ignores it.

## Step 2: make scout global in east (check `scout-global`)

A cluster shares the backends of a Service only when it marks that Service global itself. `scout` in `east` is not marked, so `west` never receives its backends.

```sh
kubectl --context "$EAST" -n "$NS" annotate service scout service.cilium.io/global=true --overwrite
```

## Step 3: replace the misspelt key on bridge (check `bridge-global`)

A trailing `-` removes an annotation. One command removes `globl` and adds the right key:

```sh
kubectl --context "$EAST" -n "$NS" annotate service bridge service.cilium.io/globl- service.cilium.io/global=true --overwrite
```

## Step 4: test the merge (checks `scout-merged` and `bridge-merged`)

Wait a few seconds for the agents to read the new state:

```sh
kubectl --context "$WEST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://scout; done' | sort | uniq -c
kubectl --context "$EAST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://bridge; done' | sort | uniq -c
```

The first command lists both `scout from west` and `scout from east`. The second lists both `bridge from west` and `bridge from east`.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Adding the right key to `bridge` without removing `globl` leaves a wrong annotation behind, and the `bridge-global` check fails.
>
> Annotating only `west` changes nothing: `west` already marks both Services global. The missing half is in `east`.
>
> Do not remove `service.cilium.io/global` from `probe` while you compare the Services; it must stay global.
