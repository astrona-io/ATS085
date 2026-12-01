# Set Request Priority With InferenceObjective

In namespace `starfleet-085-010-02-02`, the `HTTPRoute` `llama-route` sends chat requests to the `InferencePool` `llama-pool`. Interactive chat traffic must win over bulk jobs when the model servers are busy.

1. Create an `InferenceObjective` named `chat` with priority `10` that lists `llama-pool` in `poolRefs`.
2. Create an `InferenceObjective` named `batch` with priority `-5` that lists `llama-pool` in `poolRefs`.
3. Requests from `shuttle` that carry the header `x-llm-d-inference-objective` with the value `chat` or `batch` return HTTP 200 through the gateway.

Do not change the pool, the endpoint picker or the route.
