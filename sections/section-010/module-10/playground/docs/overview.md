# Overview: LLM Traffic And Model-Based Routing (Playground)

This is a playground, not a lab. It starts a fresh two-node kind cluster (Kubernetes v1.37.0) with Envoy Gateway 1.9.2, Envoy AI Gateway 1.2.0 and two simulated model servers (llm-d-inference-sim 0.4.0). There is no task, no `astrona submit` and no pass or fail.

Connect to it first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-playground-010-01)"
```

## What is in the cluster

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployment and Service `model-small` | Simulated server for the model `starfleet-small` |
| `starfleet` | Deployment and Service `model-large` | Simulated server for the model `starfleet-large` |
| `starfleet` | Gateway `starfleet-gateway` | The listener on port 80 |
| `starfleet` | AIGatewayRoute `starfleet-models` | One rule: `starfleet-small` goes to `model-small` |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |

## Practice tasks

- Find the gateway Service with `kubectl -n starfleet get svc -l gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway`.
- Send a chat request for `starfleet-small` from `shuttle` and read the `model` field of the answer.
- Add the `AIServiceBackend` `model-large` and a second rule, then send a request for `starfleet-large`.
- Send a request with a model name that has no rule and note the status code.
