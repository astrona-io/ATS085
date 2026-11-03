---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# How The Endpoint Picker Scores Pods

The endpoint picker returns one pod for each request, but a pod is only a good choice if it can start the work now and can reuse work it has already done. This part explains the signals that the picker reads from each model server, how it combines them, and where you read the decisions and the configuration.

## The signals

The picker keeps a current view of every pod in the pool. It reads this view from the metrics endpoint of each model server, which is an HTTP path that lists numbers about the server. The numbers that matter most are these:

- The queue length is the number of requests that wait for a free slot. A long queue means a new request waits before it starts.
- The KV cache utilization is the share of the key-value cache that is in use. The KV cache holds the intermediate results for the text that the server has already processed. A full cache forces the server to drop data or refuse new requests.
- The running requests count shows how busy the server is right now.
- The loaded adapters list shows which LoRA adapters are loaded. A LoRA (low-rank adaptation) adapter is a small set of extra weights that changes the behaviour of a base model. Loading an adapter takes time, so a pod that already holds it answers sooner.

The model servers must expose these metrics in a format that the picker knows. The simulated servers in the playground do so, as real servers such as vLLM do.

## Filters and scorers

The picker works in two steps. First, filters remove pods that must not receive the request, for example pods with a full queue. Second, scorers give each remaining pod a score for one property, and the picker adds the weighted scores and takes the pod with the highest total. A weight lets an operator decide which property counts more.

Typical scorers prefer a short queue, a low KV cache use, and a pod that already has the requested adapter or the beginning of the prompt in its cache. The last property is prefix cache affinity. If two requests start with the same long text, the second one is faster on the pod that processed the first, because the cache already holds that text.

```mermaid
flowchart TB
    R["request"] --> F["filters"]
    F -->|"eligible pods"| S["scorers"]
    S -->|"highest weighted score"| P["chosen pod"]
```

The diagram shows that filters decide who may be chosen and scorers decide who is best among them.

## Read the picker

The picker runs as the Deployment `llama-pool-epp`. Read its arguments and its log in the playground.

<!-- astrona:playground:renew -->

```sh
kubectl -n starfleet get deployment llama-pool-epp -o jsonpath='{.spec.template.spec.containers[0].args}{"\n"}'
kubectl -n starfleet logs deployment/llama-pool-epp --tail=30
```

The arguments name the pool and its namespace. The log lines depend on the version of the picker, so read them for the pod addresses and metrics that it mentions instead of expecting a fixed format. Look for lines that show the picker found the three pods of the pool.

## Configure the scoring

The picker reads a configuration file of the kind `EndpointPickerConfig`. The file lists plugins and a scheduling profile that sets which plugins run and with which weights. Plugin names differ between versions, so read the documentation of the picker version that you deploy. A configuration looks like this in shape:

```yaml
apiVersion: inference.networking.x-k8s.io/v1alpha1
kind: EndpointPickerConfig
plugins:
- type: queue-scorer
- type: kv-cache-utilization-scorer
- type: prefix-cache-scorer
schedulingProfiles:
- name: default
  plugins:
  - pluginRef: queue-scorer
    weight: 2
  - pluginRef: kv-cache-utilization-scorer
    weight: 2
  - pluginRef: prefix-cache-scorer
    weight: 3
```

This block only shows the structure and is not applied in the playground, because the default configuration is enough for the exercises. In a real cluster the file is mounted into the picker pod from a ConfigMap and passed with a command-line argument.

## Metrics freshness and the limits of scoring

The picker decides from metrics that it scraped a short time ago. When many requests arrive at once, all of them can see the same numbers and go to the same pod. The picker therefore also counts the requests that it has sent but that the metrics do not yet show. A pool with many pods and a slow metrics interval can still send short bursts to one pod.

Scoring also cannot fix a pool that is too small. If all pods are at full cache, the best pod is still full. The fix is more pods, or a limit on the load that enters the pool, which the next part covers.

## What to remember

The endpoint picker reads queue length, KV cache use, running requests and loaded adapters from each model server. Filters remove unfit pods, and weighted scorers rank the rest, including affinity to a prefix that is already cached. The scoring is set in the picker configuration, and the picker log shows its view of the pool. Scoring chooses between pods but cannot create capacity, so the open question is what happens to requests when the pool is overloaded.

## Common pitfalls

> [!WARNING]
> Model servers that do not expose the metrics that the picker expects give it no signal, and its choice becomes close to random. Plugin names and the configuration version change between releases, so copy them from the documentation of your exact version. Do not tune weights without a measurement, because the best weights depend on your model and traffic.
