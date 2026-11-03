---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Summary

A Service balances requests without knowing what its pods are doing. That is a poor fit for model servers, because requests differ greatly in cost, a busy server builds a queue, and a server that holds the prefix of a prompt in its KV cache answers faster. Good balancing for inference needs live data about every server.

## What you learned

The Gateway API Inference Extension adds three parts. The `InferencePool` selects the model server pods by label, names the port they serve on and references the endpoint picker. The endpoint picker is a separate Deployment that reads the metrics of the pods, scores them with plugins such as the queue scorer, the KV cache utilization scorer and the prefix cache scorer, and returns the best pod. The gateway asks the picker through external processing and forwards the request to the pod that the picker chose.

An `HTTPRoute` uses a pool as a backend when the backend reference has the group `inference.networking.k8s.io` and the kind `InferencePool`. The route conditions `Accepted` and `ResolvedRefs` show whether the gateway understood the route. Long generations need a longer request timeout on the rule. The picker needs permission to read pods and pools, and it is a single point of decision, so its failure mode matters.

The endpoint picker reads the queue length, the KV cache use, the number of running requests and the loaded adapters of each model server. Filters remove pods that cannot take the request, and weighted scorers rank the rest, including the affinity to a prefix that is already cached. Scoring chooses between pods but cannot create capacity. An `InferenceObjective` gives a class of requests a priority and attaches it to a pool with `poolRef`, so the picker sheds low priorities first when the pool is full.

- The pool replaces the Service as the backend, and it creates no virtual address.
- The endpoint picker decides, and the gateway carries the traffic.
- Scores come from plugins and weights in the picker configuration.
- Check the route conditions first, then the pool selector, then the picker log.
- The client names the priority class with the header `x-gateway-inference-objective`.
- The `failureMode` of the picker reference decides between an error and a plain balanced choice when the picker is down.

<!-- astrona:playground:destroy -->
