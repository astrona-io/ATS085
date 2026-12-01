# Export A Service With The MCS-API — Solution

You solve this lab with one `ServiceExport`, applied in both clusters. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

Store both context names. The current context `kind-astro-ats-085-lab-040-03-01` is `west`, and `kind-astro-ats-085-lab-040-03-01-east` is `east`:

```sh
WEST=kind-astro-ats-085-lab-040-03-01
EAST=kind-astro-ats-085-lab-040-03-01-east
NS=starfleet-085-040-03-01
```

Check that the Multi-Cluster Services API resources exist and that nothing is exported:

```sh
kubectl --context "$WEST" api-resources --api-group=multicluster.x-k8s.io
kubectl --context "$WEST" -n "$NS" get serviceexports,serviceimports
kubectl --context "$EAST" -n "$NS" get serviceexports,serviceimports
```

The first command lists `serviceexports` and `serviceimports`. The other two report that no resources are found.

## Step 2: export probe from both clusters (check `probe-exported`)

A `ServiceExport` has no spec. Its name and namespace say which Service to export, so it must be called `probe` and live in the namespace of the Service. Each cluster exports only its own backends, so both clusters need the object.

Save this as `serviceexport-probe.yaml`:

```yaml
apiVersion: multicluster.x-k8s.io/v1beta1
kind: ServiceExport
metadata:
  name: probe
  namespace: starfleet-085-040-03-01
```

Apply it in both clusters:

```sh
kubectl --context "$WEST" apply -f serviceexport-probe.yaml
kubectl --context "$EAST" apply -f serviceexport-probe.yaml
```

## Step 3: read the ServiceImport (check `serviceimport`)

When a Service is exported, Cilium creates a `ServiceImport` with the same name in every cluster of the set, and a derived Service that holds its virtual address:

```sh
kubectl --context "$WEST" -n "$NS" get serviceimport probe -o yaml
kubectl --context "$EAST" -n "$NS" get serviceimport probe
```

Both clusters show the `ServiceImport` `probe`. If it is missing, wait a few seconds and read the conditions of the `ServiceExport` with `kubectl describe`.

## Step 4: call both names (checks `clusterset-name` and `local-name-stays-local`)

CoreDNS answers names in the zone `clusterset.local` with the virtual address of the imported Service, which reaches the backends of every exporting cluster. The `cluster.local` name still points at the local Service:

```sh
kubectl --context "$WEST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://probe.starfleet-085-040-03-01.svc.clusterset.local; done' | sort | uniq -c
kubectl --context "$WEST" -n "$NS" exec shuttle -- sh -c 'for i in $(seq 1 20); do curl -s -m 1 http://probe.starfleet-085-040-03-01.svc.cluster.local; done' | sort | uniq -c
```

The first command lists both `probe from west` and `probe from east`. The second lists only `probe from west`.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> A `ServiceExport` in `west` alone makes the `clusterset.local` name answer from `west` only. Every cluster whose backends should join must export the Service.
>
> The `ServiceExport` must have the same name and namespace as the Service. An export with another name exports nothing.
>
> Do not add `service.cilium.io/global` to `probe`. That would make the `cluster.local` name reach `east` too, and the task keeps it local.
