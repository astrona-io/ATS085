# Combine A Wide Egress Policy With A Specific One — Solution

You solve this lab with two CiliumEgressGatewayPolicy objects. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl get nodes -L egress-node -o wide
kubectl -n starfleet-085-030-01-02 get pods -o wide --show-labels
kubectl get ciliumegressgatewaypolicy
```

The `INTERNAL-IP` column shows the node addresses. All nodes sit in one container network, so one range covers them all.

## Step 2: write the wide policy for shuttle (check `wide-policy`)

`0.0.0.0/0` matches every address, also the addresses of other Pods, Services and nodes. Traffic inside the cluster must not take the detour through the gateway, so `excludedCIDRs` lists those networks: the Pod network `10.244.0.0/16`, the Service network `10.96.0.0/12` and the `/16` around the node addresses.

## Step 3: write the specific policy for decoy (check `specific-policy`)

`decoy-partner` selects a different Pod and names only the partner network. Each policy selects one Pod, so they do not overlap.

The script below reads the network of the node addresses into `NODE_NETWORK`, writes both policies to `egress-policies.yaml` and applies them:

```sh
NODE_NETWORK=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}' | sed 's|\.[0-9]*\.[0-9]*$|.0.0/16|')
cat > egress-policies.yaml <<EOF
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: shuttle-wide
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet-085-030-01-02
  destinationCIDRs:
  - 0.0.0.0/0
  excludedCIDRs:
  - 10.244.0.0/16
  - 10.96.0.0/12
  - $NODE_NETWORK
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
---
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: decoy-partner
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: decoy
        io.kubernetes.pod.namespace: starfleet-085-030-01-02
  destinationCIDRs:
  - 198.51.100.0/24
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
EOF
kubectl apply -f egress-policies.yaml
```

## Step 4: read the egress table (checks `shuttle-uses-wide` and `decoy-uses-specific`)

Read the table on the node of the Pods:

```sh
NODE=$(kubectl -n starfleet-085-030-01-02 get pod shuttle -o jsonpath='{.spec.nodeName}')
AGENT=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=$NODE -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec $AGENT -c cilium-agent -- cilium-dbg bpf egress list
kubectl -n starfleet-085-030-01-02 get pod shuttle decoy -o custom-columns=NAME:.metadata.name,IP:.status.podIP
```

The address of `shuttle` must appear with `0.0.0.0/0`, and the address of `decoy` with `198.51.100.0/24` only. If the table is empty, wait a few seconds and read it again.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> A `0.0.0.0/0` policy without `excludedCIDRs` also sends traffic to other Pods, Services and nodes through the gateway. Exclude all three networks.
>
> Put `io.kubernetes.pod.namespace` in both pod selectors, or the policies also match Pods with the same label in other namespaces.
>
> Do not select `decoy` in `shuttle-wide`. A Pod selected by both policies gets a `0.0.0.0/0` row too.
