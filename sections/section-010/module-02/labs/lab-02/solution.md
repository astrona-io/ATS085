---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Set Request Priority With InferenceObjective: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-010-02-02)"
```

## Step 1: Read the start state

```sh
kubectl -n starfleet get inferencepool,httproute
kubectl get crd | grep inferenceobjective
```

The pool and the route exist. The custom resource definition for `InferenceObjective` must be listed.

## Step 2: Create the two objectives

Save this as `inferenceobjective-chat.yaml`:

```yaml
apiVersion: inference.networking.x-k8s.io/v1alpha2
kind: InferenceObjective
metadata:
  name: chat
  namespace: starfleet
spec:
  priority: 10
  poolRef:
    group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
```

Save this as `inferenceobjective-batch.yaml`:

```yaml
apiVersion: inference.networking.x-k8s.io/v1alpha2
kind: InferenceObjective
metadata:
  name: batch
  namespace: starfleet
spec:
  priority: -5
  poolRef:
    group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
```

Apply them:

```sh
kubectl apply -f inferenceobjective-chat.yaml
kubectl apply -f inferenceobjective-batch.yaml
```

## Step 3: Check

```sh
kubectl -n starfleet get inferenceobjective
kubectl -n starfleet get httproute llama-route -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

Both objectives are listed, and the route conditions are still `True`. A client selects an objective with the request header `x-gateway-inference-objective`.

Submit with `astrona submit -c sections/section-010/module-02/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-010-02-02`.

## Common pitfalls

> [!WARNING]
> A negative priority needs no quotes in YAML. An objective in another namespace than the pool does not apply. The pool reference needs the group, the kind and the name.
