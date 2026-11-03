---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Optimizing LLM Traffic

This section explains how to carry traffic to large language models (LLMs) through a gateway. It covers why model traffic needs its own routing, how a route picks a backend from the model name, and how the Gateway API Inference Extension chooses a model server for each request from its queue and cache.

## Modules

**LLM Traffic And Model-Based Routing**

- Explain why LLM requests differ from ordinary web requests.
- Route requests by the `model` field with an `AIGatewayRoute`.
- Name the chain from route rule to model server address.
- Set the buffer limit and the request timeout for large prompts and long answers.

**Inference-Aware Load Balancing**

- Explain why round robin wastes model server capacity.
- Name the `InferencePool`, the endpoint picker and the gateway, and say what each does.
- Create an `HTTPRoute` that uses an `InferencePool` as a backend.
- Read route conditions and the picker log to find a fault.

## Labs and quiz

The labs are marked UNTESTED: they passed static checks and have not been run. The capstone lab combines the skills of the section. The quiz has single-choice questions and a pass score of 70 percent.
