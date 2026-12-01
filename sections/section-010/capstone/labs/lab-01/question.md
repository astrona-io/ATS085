# Serve Two Models And A Pool Through One Gateway

In namespace `starfleet-085-010-cap-01`, the gateway `starfleet-gateway` serves only the model `starfleet-small` through the `AIGatewayRoute` `starfleet-models`. The server `model-large` has a `Backend` but nothing routes to it, and the `InferencePool` `llama-pool` has no route.

1. Create an `AIServiceBackend` named `model-large` with the `OpenAI` schema that points at the `Backend` `model-large`.
2. Change `starfleet-models` so that the model `starfleet-large` goes to `model-large`, and keep the rule for `starfleet-small`.
3. Create an `HTTPRoute` named `pool-route` on `starfleet-gateway` for the host name `pool.starfleet.test` that sends every path to the `InferencePool` `llama-pool`, with a request timeout of 120 seconds.
4. `pool-route` reports `Accepted` and `ResolvedRefs` as `True`.
5. From `shuttle`, both models return HTTP 200 through the gateway, and a request for a model without a rule does not.
6. From `shuttle`, a request for `starfleet-llama` with the host name `pool.starfleet.test` returns HTTP 200.

Do not change the pool, the endpoint picker, the model servers or their Backends.
