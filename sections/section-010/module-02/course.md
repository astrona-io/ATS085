---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Inference-Aware Load Balancing

A Kubernetes Service spreads requests over its pods without knowing what the pods are doing. For a web server this works well, because every request costs about the same. An LLM server is different: one request can occupy a graphics processing unit (GPU) for many seconds, and a pod that is already busy gives slow answers while a neighbour sits idle. This module explains how the Gateway API Inference Extension lets the gateway pick the pod for each request from live information about the model servers.

Keep one sentence in mind: **the InferencePool names a group of model servers, and the endpoint picker chooses one server for each request based on its queue and cache.** You will route requests to a pool of three simulated servers, read the pool object, and see which part of the system makes the choice.

The module has four parts. The first part explains why round-robin balancing is a poor fit for model servers and how the endpoint picker decides. The second part shows the `InferencePool` object and the `HTTPRoute` that sends traffic to it. The third part explains how the endpoint picker filters and scores pods. The fourth part adds request priority with the `InferenceObjective` and the failure mode of the picker.

## Learning objectives

After this module you can:

- Explain why queue length and cache use matter for choosing a model server.
- Name the three parts of the inference extension: the `InferencePool`, the endpoint picker and the gateway.
- Describe the order of events for one request, from the gateway to the chosen pod.
- Read an `InferencePool` and say which pods it selects and which Service runs its endpoint picker.
- Create an `HTTPRoute` whose backend is an `InferencePool`.
- Explain which signals the endpoint picker reads, and how filters and weighted scorers choose a pod.
- Create an `InferenceObjective` with a priority, attach it to a pool and explain which requests the picker sheds first.

## Before you start

You need the Gateway API basics: a Gateway receives traffic and an `HTTPRoute` attaches to it. A Pod is the smallest unit that runs containers, and a Service gives a set of pods one stable address.

Your playground is a two-node kind cluster running Kubernetes 1.35 with Envoy Gateway 1.9.2, Envoy AI Gateway 1.2.0 and the Gateway API Inference Extension custom resource definitions (v1.6.2). Three simulated model servers form the pool, and a Deployment runs the endpoint picker.

| Namespace | Object | What it is |
| --- | --- | --- |
| `starfleet` | Deployment `llama-pool` | Three simulated model servers for the model `starfleet-llama` |
| `starfleet` | InferencePool `llama-pool` | The group of model servers, with the endpoint picker reference |
| `starfleet` | Deployment and Service `llama-pool-epp` | The endpoint picker, on port 9002 |
| `starfleet` | Gateway `starfleet-gateway` | The listener on port 80; no route is attached yet |
| `starfleet` | Pod `shuttle` | A client pod with `curl` |

`kubectl` already points at the playground cluster. Launch the playground now and keep it running while you read the parts:

<!-- astrona:playground -->
