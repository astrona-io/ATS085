# Inference-Aware Load Balancing (Playground)

- **Slug:** ats-085-playground-010-02
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Two-node kind cluster with Envoy Gateway, Envoy AI Gateway, an InferencePool of three simulated model servers with its endpoint picker, and a Gateway with no route.

## Run it

```sh
astrona run -c sections/section-010/module-20/playground
astrona destroy ats-085-playground-010-02
```
