# Optimizing LLM Traffic

A request to a large language model (LLM) is not like a request for a web page. Its body names the model it wants, its prompt can be large, and the answer can take many seconds to arrive one token at a time. One request may cost a hundred times more than the next, and a model server can only work on a few of them at once.

A gateway that treats these requests like web traffic sends them to the wrong place, cuts them off too early and spreads them badly over the model servers. In this section, you learn how a gateway reads the model name, counts tokens, signs in to a model provider, and asks an endpoint picker which model server should take each request.

## What you will learn

The section moves from routing by model name to balancing load across model servers:

- **LLM Traffic And Model-Based Routing.** What makes LLM traffic different, how an `AIGatewayRoute` sends each model to its own backend, how to count tokens and limit usage, and how to give a backend its provider credential and priority.
- **Inference-Aware Load Balancing.** Why round robin wastes model servers, how an `HTTPRoute` sends requests to an `InferencePool`, how the endpoint picker scores the pods of the pool, and how an `InferenceObjective` gives a class of requests its priority.

## How this section works

Each module has its own playground: a kind cluster that runs Kubernetes v1.37 with Envoy Gateway, Agent Router (formerly Envoy AI Gateway) and the Gateway API Inference Extension. Simulated model servers stand in for real models, so no GPU is needed. Start the playground from the first page of the module and keep it running while you read.

When a page teaches a skill you can be graded on, a lab comes right after it. A lab gives you a short task in a fresh cluster and checks your result. Each module ends with a summary and a short knowledge check, and the capstone lab at the end combines the skills of the whole section.

## By the end of this section

You will be able to:

- explain why LLM requests need their own routing, buffer limits and timeouts;
- route requests by the model name with an `AIGatewayRoute` and the `x-ai-eg-model` header;
- describe a model server with an `AIServiceBackend` that points at an Envoy Gateway `Backend`;
- record the token count of each answer with `llmRequestCosts` and use it to limit usage;
- give a model provider its API key with a `BackendSecurityPolicy`;
- explain how the `InferencePool`, the endpoint picker and the gateway work together;
- send requests to an `InferencePool` with an `HTTPRoute`, and read the route conditions and the picker log to find a fault;
- set request priorities with `InferenceObjective` objects and send a request with its objective header.
