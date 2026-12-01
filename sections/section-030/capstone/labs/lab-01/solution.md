# Build An Egress Path For One Team — Solution

You solve this lab with one node label and one CiliumEgressGatewayPolicy. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get nodes -L egress-node -o wide
kubectl get pods -A -l app=shuttle -o wide
kubectl -n starfleet-085-030-cap-01 get pods --show-labels
kubectl get ciliumegressgatewaypolicy
```

Two Pods in two namespaces carry `app=shuttle`. All three example Pods run on `<cluster>-worker2`.

## Step 2: label the gateway node (check `gateway-labelled`)

A policy finds its gateway by label. Label the worker that does not run the Pods, so the traffic really leaves through another node. The commands read the node name prefix into `CLUSTER`:

```sh
CLUSTER=$(kubectl get nodes -o name | sed -n 's|^node/\(.*\)-control-plane$|\1|p')
kubectl label node "$CLUSTER-worker" egress-node=true --overwrite
```

## Step 3: write the policy (checks `policy-selector`, `policy-destinations` and `policy-gateway`)

The label `io.kubernetes.pod.namespace` keeps `dock` out: it carries `app=shuttle` too, but in another namespace. `excludedCIDRs` takes `198.51.100.0/28` back out of the destination, so that range leaves from the node of the Pod with the node address.

Save this as `egress-policy.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: starfleet-egress
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet-085-030-cap-01
  destinationCIDRs:
  - 198.51.100.0/24
  excludedCIDRs:
  - 198.51.100.0/28
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
```

Apply it:

```sh
kubectl apply -f egress-policy.yaml
```

## Step 4: read the egress table (check `egress-entries`)

```sh
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$CLUSTER-worker2 -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl get pods -A -o wide | grep -E 'shuttle|decoy|dock'
kubectl get node "$CLUSTER-worker" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

The table must have a row with the address of `shuttle`, `198.51.100.0/24` and the address of `<cluster>-worker`. The addresses of `decoy` and `dock` must not appear. If the table is empty, wait a few seconds and read it again.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Without `io.kubernetes.pod.namespace` in the pod selector, `dock` in `harbor-085-030-cap-01` matches too, because it carries `app=shuttle`.
>
> Label only `<cluster>-worker`. If `<cluster>-worker2` carries the label as well, the agents may pick it, and the row names the wrong gateway.
>
> `excludedCIDRs` must lie inside `destinationCIDRs`. Do not add `198.51.100.0/28` to the destinations as well.
