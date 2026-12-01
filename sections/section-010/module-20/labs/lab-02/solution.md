# Set Request Priority With InferenceObjective — Solution

You solve this lab with two `InferenceObjective` objects. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check below turns green as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-085-010-02-02 get inferencepool,httproute
kubectl api-resources --api-group=llm-d.ai
```

The pool and the route exist. The `InferenceObjective` kind belongs to the API group `llm-d.ai`, version `v1`. It moved there from the Gateway API Inference Extension in extension v1.6.0.

## Step 2: create the chat objective (check `chat-objective`)

An objective gives a class of requests a priority. A higher number is more important, and a request without an objective counts as priority 0. `poolRefs` ties the objective to the pool; the group and the kind default to the `InferencePool` of the extension, but writing them out makes the reference clear.

Save this as `inferenceobjective-chat.yaml`:

```yaml
apiVersion: llm-d.ai/v1
kind: InferenceObjective
metadata:
  name: chat
  namespace: starfleet-085-010-02-02
spec:
  priority: 10
  poolRefs:
  - group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
```

## Step 3: create the batch objective (check `batch-objective`)

The bulk jobs get a negative priority, so the picker drops them first when the pool is full. A negative number needs no quotes in YAML.

Save this as `inferenceobjective-batch.yaml`:

```yaml
apiVersion: llm-d.ai/v1
kind: InferenceObjective
metadata:
  name: batch
  namespace: starfleet-085-010-02-02
spec:
  priority: -5
  poolRefs:
  - group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
```

Apply both:

```sh
kubectl apply -f inferenceobjective-chat.yaml
kubectl apply -f inferenceobjective-batch.yaml
kubectl -n starfleet-085-010-02-02 get inferenceobjective
```

## Step 4: send tagged requests (check `tagged-requests-answer`)

A client names its objective with the header `x-llm-d-inference-objective`:

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet-085-010-02-02 get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
for objective in chat batch; do
  kubectl -n starfleet-085-010-02-02 exec shuttle -- curl -s -o /dev/null -w "$objective %{http_code}\n" \
    -H "x-llm-d-inference-objective: $objective" -H 'Content-Type: application/json' \
    -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' \
    "http://$GATEWAY_SERVICE.starfleet-085-010-02-02:80/v1/chat/completions"
done
```

Both lines must end in `200`. The idle pool serves both classes; the priority only shows when the pool is saturated and the picker sheds the `batch` requests first.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> Older guides use `inference.networking.x-k8s.io/v1alpha2` with a single `poolRef`. That version is gone; use `llm-d.ai/v1` and the list `poolRefs`.
>
> Create the objectives in the namespace of the pool. An objective in another namespace, or one that names a pool that does not exist, has no effect.
>
> Do not quote the priority. `"10"` is a string and the API server rejects it.
