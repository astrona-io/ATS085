# LLM Traffic And Model-Based Routing (Playground)

- **Slug:** ats-085-playground-010-01
- **Type:** Astrona playground. A clean environment with no task and no grading. UNTESTED: static checks only.

Two-node kind cluster with Envoy Gateway, Envoy AI Gateway and two simulated model servers. The route knows only the model starfleet-small.

## Run it

```sh
astrona run -c sections/section-010/module-10/playground
astrona destroy ats-085-playground-010-01
```
