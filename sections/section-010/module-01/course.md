---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# LLM Traffic And Model-Based Routing

A large language model (LLM) is a program that generates text from a text prompt. Applications reach an LLM through an HTTP API, and the most common API shape is the OpenAI-compatible chat completions API: the client sends `POST /v1/chat/completions` with a JSON body, and the server answers with generated text. This traffic looks like normal HTTP, but it behaves differently from the web traffic that gateways were designed for. This module explains why, and shows how a gateway reads the model name from the request body and sends the request to the right group of model servers.

Keep one sentence in mind: **an LLM request carries its routing key, the model name, inside the JSON body, so the gateway must parse the body before it can choose a backend.** You will send requests to simulated model servers through an Envoy Gateway that runs Envoy AI Gateway, read the objects that define the routes, and see what happens for a model that no rule matches.

The module has four parts. The first part explains how LLM traffic differs from ordinary HTTP traffic and which components of the stack handle it. The second part explains the `AIGatewayRoute`, the `AIServiceBackend` and the `Backend`, and the timeout and buffer settings that long LLM responses need. The third part counts tokens with `llmRequestCosts` and turns the counts into a rate limit. The fourth part adds provider credentials with a `BackendSecurityPolicy`, and backend weights, priorities and model name overrides.

## Learning objectives

After this module you can:

- Describe four properties of LLM traffic that change how a gateway must treat it: the model name in the body, large bodies, streamed responses and long response times.
- Name the components of the stack and say which one parses the body and which one forwards the request.
- Read an `AIGatewayRoute` and say which backend receives a request for a given model name.
- Add a model to the gateway with an `AIServiceBackend`, a `Backend` and a route rule.
- Explain what happens to a request whose model name matches no rule.
- Turn the token counts of a response into named metadata with `llmRequestCosts` and limit usage by tokens instead of requests.
- Attach a provider key to a backend with a `BackendSecurityPolicy` and define weights, priority fallback and `modelNameOverride`.

## Before you start

You need Kubernetes basics and the idea of the Gateway API: a Gateway is a listener that receives traffic, and a route attaches to it and says where the traffic goes.

Your playground is a two-node kind cluster running Kubernetes 1.35. It has Envoy Gateway 1.9.2, Envoy AI Gateway 1.2.0 and the Gateway API Inference Extension custom resource definitions. Two simulated model servers stand in for real models, so no graphics processing unit (GPU) is needed. A simulated server answers the same API as a real one, but it generates fixed text.

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployment and Service `model-small` | A simulated server for the model `starfleet-small` on port 8000 |
| `starfleet` | Deployment and Service `model-large` | A simulated server for the model `starfleet-large` on port 8000 |
| `starfleet` | Gateway `starfleet-gateway` | The listener on port 80 |
| `starfleet` | AIGatewayRoute `starfleet-models` | The route that chooses a backend by model name |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
