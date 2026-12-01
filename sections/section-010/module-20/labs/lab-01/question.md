# Serve A Model Through An InferencePool

In namespace `starfleet-085-010-02-01`, three model servers for `starfleet-llama` form the `InferencePool` `llama-pool` behind an endpoint picker. The gateway `starfleet-gateway` has no route, so the pod `shuttle` cannot reach the model.

1. Create an `HTTPRoute` named `llama-route` that attaches to `starfleet-gateway` and sends every path to the `InferencePool` `llama-pool`.
2. Give its rule a request timeout of 120 seconds.
3. The route reports `Accepted` and `ResolvedRefs` as `True`.
4. A chat request for `starfleet-llama` from `shuttle` through the gateway returns HTTP 200.

Do not change the pool, the endpoint picker or the model servers, and do not create a Service for the model servers.
