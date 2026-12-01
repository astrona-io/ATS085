# Send A Pod Through The Egress Gateway — Solution

You solve this lab with one CiliumEgressGatewayPolicy. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get nodes -L egress-node
kubectl -n starfleet-085-030-01-01 get pods -o wide --show-labels
kubectl get ciliumegressgatewaypolicy
```

The worker that ends in `-worker` carries `egress-node=true`. Both Pods run on the worker that ends in `-worker2`, and no policy exists yet.

## Step 2: select the shuttle Pod (check `policy-selector`)

The policy is cluster-scoped, so it has no namespace of its own. Its `podSelector` therefore needs the label `io.kubernetes.pod.namespace` next to `app: shuttle`. Without it, a Pod labelled `app=shuttle` in any other namespace would also leave through the gateway.

## Step 3: set the destination and the gateway (checks `policy-destination` and `policy-gateway`)

`destinationCIDRs` lists the networks that go through the gateway. `egressGateway.nodeSelector` picks the gateway node by label, and `interface: eth0` tells Cilium to use the first address of that interface as the source.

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
        io.kubernetes.pod.namespace: starfleet-085-030-01-01
  destinationCIDRs:
  - 198.51.100.0/24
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

## Step 4: read the egress table (check `shuttle-routed`)

The agent on each node keeps a table of the Pods on that node that a policy selects. Read it on the node of `shuttle`:

```sh
NODE=$(kubectl -n starfleet-085-030-01-01 get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl -n starfleet-085-030-01-01 get pod shuttle decoy -o custom-columns=NAME:.metadata.name,IP:.status.podIP
kubectl get node -l egress-node=true -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

The table must have a row with the address of `shuttle`, the destination `198.51.100.0/24` and the address of the gateway node. No row may have the address of `decoy`. If the table is empty, wait a few seconds and read it again.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Put `io.kubernetes.pod.namespace` in the pod selector. Without it, the policy also matches Pods labelled `app=shuttle` in other namespaces.
>
> Set `interface` or `egressIP`, not both. This task asks for `interface: eth0`.
>
> The table of an agent lists only the Pods on its own node. Read it on the node of `shuttle`, not on the gateway node.
