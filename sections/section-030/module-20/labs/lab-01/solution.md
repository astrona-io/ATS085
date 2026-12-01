# Narrow An Egress Policy — Solution

You solve this lab by editing one CiliumEgressGatewayPolicy. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get ciliumegressgatewaypolicy starfleet-egress -o yaml
kubectl -n starfleet-085-030-02-01 get pods -o wide --show-labels
```

The selector names only the namespace, so both Pods match, and the destination `0.0.0.0/0` matches every address. Only `shuttle` carries `egress=required`.

## Step 2: select by label (check `policy-selector`)

Add `egress: required` to `matchLabels` and keep `io.kubernetes.pod.namespace`. Both labels must match, so `decoy` drops out.

## Step 3: narrow the destination (check `policy-destination`)

Replace `0.0.0.0/0` with `198.51.100.0/24`. `excludedCIDRs` takes a part of a destination back out: traffic to `198.51.100.0/28` leaves from the node of the Pod with the node address, as if no policy existed.

Save the whole policy as `egress-policy.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: starfleet-egress
spec:
  selectors:
  - podSelector:
      matchLabels:
        egress: required
        io.kubernetes.pod.namespace: starfleet-085-030-02-01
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

## Step 4: read the egress table (checks `shuttle-narrow` and `decoy-released`)

```sh
NODE=$(kubectl -n starfleet-085-030-02-01 get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl -n starfleet-085-030-02-01 get pod shuttle decoy -o custom-columns=NAME:.metadata.name,IP:.status.podIP
```

The address of `shuttle` must appear with `198.51.100.0/24` only, and the address of `decoy` must be gone. The agent rebuilds the table a few seconds after the change.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Keep `io.kubernetes.pod.namespace` in the selector when you add `egress: required`. Without it, Pods with that label in other namespaces match too.
>
> Do not delete the policy and create a new one under another name. The task changes `starfleet-egress`, and a second policy fails every check.
>
> Do not change `egressGateway`. The gateway selector and the interface must stay as they were.
