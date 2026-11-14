<p align="center">
  <a href="https://astrona.io/courses/certified-kubernetes-network-engineer-ckne">
    <img src="https://astrona.io/courses/certified-kubernetes-network-engineer-ckne/domains/ATS085.svg" alt="ATS085: Advanced Traffic Management, part of the Certified Kubernetes Network Engineer course on Astrona" width="100%">
  </a>
</p>

# ATS085 — CKNE: Advanced Traffic Management

Certified Kubernetes Network Engineer (CKNE): Advanced Traffic Management, worth 20% of the published curriculum. This repository belongs to the [ATP017 training path](https://github.com/astrona-io/ATP017).

**Status:** Under development. CKNE is under development, so the curriculum is provisional.

Each section has two to four modules. A module has a landing page, four reading parts and a summary. Each module has a private playground and one or two graded labs. Each section ends with a capstone lab and a quiz, and the course ends with a final domain quiz. Technical content is draft. All playgrounds and labs are **UNTESTED**: they passed static checks only (`astrona validate`, `bash -n`, a YAML parse) and have not been run.

## Course Outline

| Section | Official objective | Modules |
| --- | --- | --- |
| 010 | Optimizing LLM Traffic | 2 |
| 020 | Implementing Routing to Expose Networks | 4 |
| 030 | Configuring Egress Gateways for Cluster Exit Traffic | 2 |
| 040 | Implementing Cross Cluster Service Discovery and Load Balancing | 3 |

## Labs

| Section / module | Module | Labs |
| --- | --- | --- |
| 010 / 01 | LLM Traffic And Model-Based Routing | Route LLM Requests By Model Name; Add Token Costs And A Provider Credential |
| 010 / 02 | Inference-Aware Load Balancing | Serve A Model Through An InferencePool; Set Request Priority With InferenceObjective |
| 010 / cap | Capstone | LLM Traffic Capstone |
| 020 / 01 | Exposing Services With Gateway API | Route Requests With An HTTPRoute; Serve HTTPS And Redirect HTTP On A Gateway |
| 020 / 02 | LoadBalancer Addresses And Layer 2 Announcements | Give A Service An Address And Announce It; Select Services And Share An Address |
| 020 / 03 | BGP Advertisement Of Service Addresses | Peer A Cluster With A BGP Router And Advertise A Service |
| 020 / 04 | Cilium Ingress | Route Requests With An Ingress |
| 020 / cap | Capstone | Routing To Expose Networks Capstone |
| 030 / 01 | Controlling What Leaves The Cluster | Send A Pod Through The Egress Gateway; Combine A Wide Egress Policy With A Specific One |
| 030 / 02 | Egress Gateway With A Fixed Source Address | Narrow An Egress Policy; Move The Gateway Node By Changing Labels |
| 030 / cap | Capstone | Egress Gateways Capstone |
| 040 / 01 | Service Discovery Across Clusters | Make A Service Global In Two Clusters; Allow Only One Cluster With A Network Policy |
| 040 / 02 | Load Balancing And Failover Across Clusters | Prefer Local Backends And Stop Offering One Service; Find Why Global Services Do Not Merge |
| 040 / 03 | Multi-Cluster Services API | Export A Service With The MCS-API |
| 040 / cap | Capstone | Cross Cluster Capstone |

See [CURRICULUM.md](CURRICULUM.md) for the objective map, [AUTHORING.yaml](AUTHORING.yaml) for the build plan, [astrona.yaml](astrona.yaml) for the course manifest and [CLAUDE.md](CLAUDE.md) for writing and environment rules.

Curriculum source: [official CKNE page](https://training.linuxfoundation.org/kubernetes-network-engineer-program/), checked 2026-10-10.
License: [Apache-2.0](LICENSE). Curriculum objectives retain attribution to The Linux Foundation and CNCF; see [CNCF curriculum licensing](https://github.com/cncf/curriculum).
