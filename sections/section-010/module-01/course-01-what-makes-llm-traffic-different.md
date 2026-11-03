---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# What Makes LLM Traffic Different

A gateway that routes web traffic usually looks at the host name, the path and a few headers. It treats the body as opaque bytes and forwards it. LLM traffic breaks several of these habits. The routing key is in the body, the body can be large, the response arrives as a stream, and one request can run for minutes. This part explains each property and then shows the components that handle it in this course.

## The shape of an LLM request

The chat completions API is a plain HTTP API. The client sends a JSON document that names a model and lists messages. The server returns a JSON document with the generated message and a usage block that counts tokens. A token is a piece of text, often a word or part of a word, that the model reads or writes. Providers and operators measure cost and capacity in tokens, not in requests.

A request looks like this. The field `model` selects which model must answer. The field `messages` holds the conversation so far.

```json
{
  "model": "starfleet-small",
  "messages": [
    {"role": "user", "content": "Hello"}
  ]
}
```

The path is the same for every model: `/v1/chat/completions`. A path match or a host match cannot tell the models apart. Only the value of `model` inside the body can. This is the first property: the routing key is in the body.

## Four properties that change gateway behaviour

The body carries the routing key. A gateway that routes by model must read the request body, parse the JSON and copy the value of `model` into a header. Routing rules then match on that header like on any other header.

The body can be large. A prompt can contain a long document, a long conversation history or many examples, and it can reach several megabytes. A proxy buffers a request body in memory when it must inspect it. The buffer limit of the listener must therefore be higher than the largest prompt, or the proxy rejects the request.

The response is a stream. A model produces tokens one after another, and with `"stream": true` the server sends each token as a server-sent event (SSE) as soon as it exists. A server-sent event is a chunk of an HTTP response that the server keeps open and keeps writing to. The proxy must pass every chunk on at once and must not wait for the end of the response.

The response is slow. A web request often takes milliseconds. An LLM request can take many seconds or minutes because the model generates one token at a time. A default route timeout of 15 or 30 seconds cuts off long answers in the middle.

```mermaid
flowchart LR
    C["client"] -->|"POST with model in body"| G["gateway"]
    G -->|"reads body, sets model header"| R["route rules"]
    R -->|"model: starfleet-small"| S["model-small"]
    R -->|"model: starfleet-large"| L["model-large"]
```

The diagram shows the order: the gateway reads the body first, copies the model name into a header, and only then the route rules pick the backend.

## The components of the stack

Four components take part in the exercises of this module.

- Envoy is the proxy that carries the traffic. It is an open-source proxy that listens on ports, matches routes and forwards requests.
- Envoy Gateway is a controller that implements the Kubernetes Gateway API. It watches `Gateway` and `HTTPRoute` objects and configures Envoy. When you create a `Gateway`, it starts the Envoy Deployment and Service for it.
- Envoy AI Gateway is a second controller that adds the AI-specific objects. It runs next to Envoy Gateway and extends the configuration that Envoy Gateway generates. It adds a filter to Envoy that parses the request body and sets the header `x-ai-eg-model`.
- The model servers answer the requests. In the playground they are simulated servers that speak the OpenAI-compatible API.

The filter works through the external processing (ext_proc) mechanism of Envoy. External processing means that Envoy sends the request headers and body to a separate gRPC service and applies the changes that the service returns. Envoy AI Gateway runs such a service. It reads the model name from the body and returns a header change, and Envoy then matches routes on the new header.

## Try it

First, look at the components. The next commands need no setup.

<!-- astrona:playground:renew -->

List the controllers and the objects that define the route.

```sh
kubectl -n envoy-gateway-system get deployment
kubectl -n envoy-ai-gateway-system get deployment
kubectl -n starfleet get gateway,aigatewayroute,aiservicebackend
```

The first command shows the Envoy Gateway controller. The second shows the AI Gateway controller. The third lists the objects of the exercise and their status.

Next, find the Service that Envoy Gateway created for the gateway. Its name contains a generated suffix, so look it up by label and keep it in a shell variable.

```sh
GATEWAY_SERVICE=$(kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway -o jsonpath='{.items[0].metadata.name}')
echo $GATEWAY_SERVICE
```

Last, send one chat request from the `shuttle` pod and read the answer. The `-i` option of `curl` prints the response headers as well.

```sh
kubectl -n starfleet exec shuttle -- curl -s -i -H 'Content-Type: application/json' -d '{"model":"starfleet-small","messages":[{"role":"user","content":"Hello"}]}' http://$GATEWAY_SERVICE.starfleet:80/v1/chat/completions
```

The status line must be `HTTP/1.1 200 OK`, and the JSON body names the model `starfleet-small`. The simulated server generates fixed text, so the words in the answer do not matter. Run the same command with the model `starfleet-large` to reach the other server.

## Why not route by path

A common first idea is to give each model its own path, such as `/small/v1/chat/completions`. This breaks the clients. Software development kits (SDKs) for the chat completions API build the path themselves and only let the user set a base address and a model name. A gateway that routes by model name keeps the standard API and moves the choice to the place where the operator controls it.

A second reason is control. When the model name is a routing key, the operator can move a model to new servers, split its traffic between two backends or retire it without changing any client.

## What to remember

LLM traffic puts the routing key in the body, sends large bodies, answers with streams and takes a long time. Envoy carries the traffic, Envoy Gateway implements the Gateway API, and Envoy AI Gateway adds a filter that reads the model name from the body and sets a header. The open question is how the route objects express the match, and how the backends are declared. The next part answers it.

## Common pitfalls

> [!WARNING]
> A `200` status with an empty or wrong answer does not prove that routing works. Check that the `model` field of the response names the model you asked for. Also remember that the gateway Service name has a generated suffix: if `$GATEWAY_SERVICE` is empty, the label selector found no Service, and the Gateway is probably not programmed yet. Check `kubectl -n starfleet get gateway`.
