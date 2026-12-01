---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Request Priority With InferenceObjective

A pool has a fixed capacity. When it is full, some requests must wait or fail, and the operator wants the important ones, such as interactive chat, to win over batch jobs. This part shows the `InferenceObjective` object that gives a priority to a class of requests, and the failure mode setting that decides what happens when the picker itself is down.

## Why a pool needs priorities

Without priorities, every request has the same value. A batch job that sends thousands of summaries can fill the queues, and a person who waits for a chat answer waits behind them. With priorities, the picker sheds the requests of low priority first when the pool is saturated, and it keeps room for the requests of high priority.

The request says which objective it belongs to. The client sets the header `x-llm-d-inference-objective` to the name of an objective, and the picker looks up the priority of that objective. The picker still accepts the old header name `x-gateway-inference-objective` as an alias.

## The InferenceObjective object

An `InferenceObjective` has an integer `priority` and names the pools it applies to. A higher number means a more important request, and a request with no objective counts as priority `0`. The object used to ship with the Gateway API Inference Extension, but since extension v1.6.0 it belongs to the llm-d project: its API group is `llm-d.ai`, its version is `v1`, and the pools are listed in `poolRefs` (or chosen by label with `poolSelector`). Older guides show `inference.networking.x-k8s.io/v1alpha2` with a single `poolRef`; that version is gone from the extension. Look at what exists in the playground.

<!-- astrona:playground:renew -->

```sh
kubectl api-resources --api-group=llm-d.ai
kubectl -n starfleet get inferenceobjectives
```

The first command lists the resource kinds that the extension installed. The second lists the objectives in the namespace, which are none at the start. Create two objectives for the pool.

Save this as `inferenceobjective-chat.yaml`:

```yaml
apiVersion: llm-d.ai/v1
kind: InferenceObjective
metadata:
  name: chat
  namespace: starfleet
spec:
  priority: 10
  poolRefs:
  - group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
```

Apply it:

```sh
kubectl apply -f inferenceobjective-chat.yaml
```

Save this as `inferenceobjective-batch.yaml`:

```yaml
apiVersion: llm-d.ai/v1
kind: InferenceObjective
metadata:
  name: batch
  namespace: starfleet
spec:
  priority: -5
  poolRefs:
  - group: inference.networking.k8s.io
    kind: InferencePool
    name: llama-pool
```

Apply it:

```sh
kubectl apply -f inferenceobjective-batch.yaml
```

The `poolRefs` list ties the objective to the pool, and the priority of `chat` is higher than the priority of `batch`. Then check that both exist and read their status:

```sh
kubectl -n starfleet get inferenceobjectives
```

## Send a request with an objective

The client chooses the objective with a header. Send one request for each.

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'x-llm-d-inference-objective: chat' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null -w '%{http_code}\n' -H 'x-llm-d-inference-objective: batch' -H 'Content-Type: application/json' -d '{"model":"starfleet-llama","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

Both requests return a code. The difference shows only under load: when the pool is saturated, the picker rejects requests of the lower priority first, usually with a `429` or `503` response. A single request to an idle pool never shows it.

```mermaid
flowchart TB
    C["chat request, priority 10"] --> E["endpoint picker"]
    B["batch request, priority -5"] --> E
    E -->|"pool has room"| P["pod"]
    E -->|"pool saturated: batch is shed first"| X["rejected"]
```

The diagram shows that both classes reach the pod when there is room, and that only the lower priority is rejected when there is not.

## What happens when the picker is unavailable

The `InferencePool` field `endpointPickerRef.failureMode` decides what the gateway does when it cannot reach the picker. The value `FailClose` is the default: the gateway returns an error, because it cannot make a safe choice. The value `FailOpen` lets the gateway send the request to any pod in the pool, using its normal balancing. Read the current value:

```sh
kubectl -n starfleet get inferencepool llama-pool -o jsonpath='{.spec.endpointPickerRef.failureMode}{"\n"}'
```

An empty answer means the default. Choose `FailOpen` when availability matters more than the best pod, and `FailClose` when sending a request to a wrong pod is worse than an error.

## What to remember

An `InferenceObjective` gives a class of requests a number for its priority and attaches it to a pool with `poolRefs`. The client names the class with the header `x-llm-d-inference-objective`, and the picker sheds low priorities first when the pool is full. The `failureMode` of the picker reference decides between an error and a plain balanced choice when the picker is down. Together with the scoring of pods, these settings define how an inference pool behaves under load and under failure.

## Common pitfalls

> [!WARNING]
> A request without the objective header has the default priority, so it can be shed before or after your named classes depending on their numbers. An objective that points at a pool name that does not exist has no effect. The API version of the objective can change between releases, so check it with `kubectl api-resources` before you apply the examples to another cluster.
