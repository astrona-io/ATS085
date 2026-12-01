# Why Inference Needs Its Own Balancing

A Service chooses a pod without looking at the pod. The kube-proxy or the proxy of a gateway applies a simple rule, such as round robin or random choice, and counts every request as equal. This part shows why that rule fails for model servers, which signals a better choice needs, and which component reads those signals.

## Why round robin fails for model servers

A model server holds the model weights in GPU memory and generates tokens in batches. It keeps a queue of waiting requests and a key-value (KV) cache. The KV cache stores the intermediate results of the tokens that the server already processed, so it does not repeat work. Three facts follow.

Requests are not equal. A short prompt with a short answer takes a fraction of a second. A long prompt with a long answer takes much longer. Round robin hands the same number of requests to each pod, but the work per pod can differ by a large factor.

Queues grow quickly. A server that is already full puts a new request in a queue, and the time to the first token rises with the queue length. A pod with an empty queue would answer at once.

Caches help only on the right pod. When two requests start with the same long prefix, such as the same system prompt, the server that handled the first request still has the prefix in its KV cache. Sending the second request to the same server skips most of the work. Round robin ignores this and sends it elsewhere.

A good balancer for inference therefore needs live data from each pod: the length of its queue, the use of its KV cache, and which prefixes it holds.

## The three parts of the extension

The Gateway API Inference Extension defines how a gateway gets that data and uses it. It has three parts.

- The `InferencePool` is a Kubernetes custom resource. It selects the model server pods by label and names the port they serve on. It also references the endpoint picker. It plays the role that a Service plays for ordinary traffic, but it does not create a virtual IP address.
- The endpoint picker (EPP) is a small server that runs as its own Deployment. It watches the pods of the pool, reads their metrics and chooses one pod for each request. It scores every pod and returns the address of the best one.
- The gateway is a proxy that supports the extension. It sends the request information to the endpoint picker over external processing, receives the chosen address and forwards the request to exactly that pod.

```mermaid
sequenceDiagram
    participant C as client
    participant G as gateway
    participant E as endpoint picker
    participant P as chosen pod
    C->>G: "chat request"
    G->>E: "ext_proc: headers and body"
    E-->>G: "address of the chosen pod"
    G->>P: "request to that address"
    P-->>C: "response"
```

The diagram shows that the endpoint picker only decides. The gateway still carries the request and the response, so the endpoint picker is not in the data path of the answer.

## How the endpoint picker scores pods

The endpoint picker runs a set of plugins that you choose in its configuration file. A scorer gives each pod a number between zero and one, and the profile adds the scores with weights. The pod with the highest sum wins.

The configuration used in the playground names three scorers. The queue scorer prefers pods with a short queue. The KV cache utilization scorer prefers pods with free cache space. The prefix cache scorer prefers pods that already hold the prefix of the prompt. The profile gives them weights 2, 2 and 3.

The endpoint picker collects the data from the metrics endpoint of each model server. Real vLLM servers publish queue length and cache use as Prometheus metrics, and a metrics data source plugin reads them. The simulated servers in the playground publish similar metrics.

## Try it

First, look at the three parts in the cluster. The next commands need no setup.

List the pool pods, the pool object and the endpoint picker.

```sh
kubectl -n starfleet get pods -l app=llama-pool -o wide
kubectl -n starfleet get inferencepool llama-pool
kubectl -n starfleet get deployment,service llama-pool-epp
```

The first command shows three model server pods. The second shows the pool. The third shows that the endpoint picker is an ordinary Deployment with a Service on port 9002.

Next, read the configuration of the endpoint picker.

```sh
kubectl -n starfleet get configmap llama-pool-epp-plugins -o jsonpath='{.data.default-plugins\.yaml}'
```

The output lists the scorer plugins and the scheduling profile with the weights. Last, read the log of the endpoint picker to confirm that it started and found the pool.

```sh
kubectl -n starfleet logs deployment/llama-pool-epp --tail=20
```

The log is in JSON format because the Deployment sets `--zap-encoder json`. A log without errors and with lines about the pool means that the endpoint picker found the pods it must watch.

## What the pool does not do

The pool does not replace the Service layer for other purposes. It does not give clients a stable address and it does not create a DNS name. Clients still send requests to the gateway, and the gateway uses the pool to resolve the backend. The pool also does not scale the model servers. Scaling is a separate job for a Deployment or an autoscaler.

Another point matters for failures. The endpoint picker is a single point of decision. If it is not reachable, the gateway cannot choose a pod. The `endpointPickerRef` field of the pool has a `failureMode` that decides what the gateway does then: `FailClose`, the default, fails the request, and `FailOpen` lets the request go on without the picker's choice, so the gateway itself picks a pool pod.

The pool also does not read the model name. All pods of one pool serve the same base model, so a gateway that serves several models needs one pool per model and a way to tell the requests apart. An OpenAI-style request carries the model name in the `model` field of its JSON body, and an `HTTPRoute` can match only headers, paths and query parameters. A body-based router fills this gap: it is an extra filter in the gateway that copies the `model` field into the request header `X-Gateway-Model-Name`. An `HTTPRoute` can then match that header and send each model to its own pool. This model-based routing works the same way as the `x-ai-eg-model` header that Envoy AI Gateway sets.

## What to remember

Model servers differ in queue length, cache use and cached prefixes, so round robin wastes capacity. The inference extension adds an `InferencePool` that selects the pods, an endpoint picker that scores them and a gateway that asks the picker for each request. The scores come from plugins and weights in the picker configuration. The open question is how an `HTTPRoute` connects the gateway to the pool, and the next part answers it.

## Common pitfalls

> [!WARNING]
> A pool with no ready pods or with a wrong selector gives the endpoint picker nothing to choose from, and requests fail. Check that the labels in `spec.selector.matchLabels` match the pod labels, and that the endpoint picker pod is ready. Also remember that the picker only chooses a pod. It does not retry a request that failed on the pod.
