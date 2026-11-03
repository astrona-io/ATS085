# ATS085 — CKNE: Advanced Traffic Management

Certified Kubernetes Network Engineer (CKNE): Advanced Traffic Management, worth 20% of the published curriculum. This repository belongs to the [ATP017 training path](https://github.com/astrona-io/ATP017).

**Status:** Under development. CKNE is under development, so the curriculum is provisional.

Each section has two modules with a landing page, two reading parts and a summary. Each module has a private playground and a graded lab. Each section ends with a capstone lab and a quiz, and the course ends with a final domain quiz. Technical content is draft. All playgrounds and labs are **UNTESTED**: they passed static checks only (`astrona validate`, `bash -n`, a YAML parse) and have not been run.

## Course Outline

| Section | Official objective | Modules |
| --- | --- | --- |
| 010 | Optimizing LLM Traffic | 2 |
| 020 | Implementing Routing to Expose Networks | 2 |
| 030 | Configuring Egress Gateways for Cluster Exit Traffic | 2 |
| 040 | Implementing Cross Cluster Service Discovery and Load Balancing | 2 |

## Labs

| Section / module | Module | Lab |
| --- | --- | --- |
| 010 / 01 | LLM Traffic And Model-Based Routing | Route LLM Requests By Model Name |
| 010 / 02 | Inference-Aware Load Balancing | Serve A Model Through An InferencePool |
| 010 / cap | Capstone | LLM Traffic Capstone |
| 020 / 01 | Exposing Services With Gateway API | Publish Two Services Through One Gateway |
| 020 / 02 | LoadBalancer Addresses And Layer 2 Announcements | Assign An Address From An IP Pool |
| 020 / cap | Capstone | Routing To Expose Networks Capstone |
| 030 / 01 | Controlling What Leaves The Cluster | Allow Egress Only To Approved Destinations |
| 030 / 02 | Egress Gateway With A Fixed Source Address | Send Pod Traffic Out Through The Egress Node |
| 030 / cap | Capstone | Egress Gateways Capstone |
| 040 / 01 | Service Discovery Across Clusters | Share A Service Across Two Clusters |
| 040 / 02 | Load Balancing And Failover Across Clusters | Prefer Local Backends With Remote Failover |
| 040 / cap | Capstone | Cross Cluster Capstone |

See [CURRICULUM.md](CURRICULUM.md) for the objective map, [AUTHORING.yaml](AUTHORING.yaml) for the build plan, [astrona.yaml](astrona.yaml) for the course manifest and [CLAUDE.md](CLAUDE.md) for writing and environment rules.

Curriculum source: [official CKNE page](https://training.linuxfoundation.org/kubernetes-network-engineer-program/), checked 2026-10-10.
License: [Apache-2.0](LICENSE). Curriculum objectives retain attribution to The Linux Foundation and CNCF; see [CNCF curriculum licensing](https://github.com/cncf/curriculum).
