<p align="center">
  <a href="https://astrona.io/courses/certified-kubernetes-network-engineer-ckne">
    <img src="https://astrona.io/courses/certified-kubernetes-network-engineer-ckne/domains/ATS085.svg" alt="ATS085: Advanced Traffic Management, part of the Certified Kubernetes Network Engineer course on Astrona" width="100%">
  </a>
</p>

# Certified Kubernetes Network Engineer (CKNE) - Advanced Traffic Management (ATS085)

Learn to steer traffic into, out of and between Kubernetes clusters. This course covers the Advanced Traffic Management domain of the Certified Kubernetes Network Engineer (CKNE) exam, which is 20% of the score.

You read how each piece works, try it in your own playground, and then prove it in a graded lab. Take the course on [Astrona](https://astrona.io/courses/certified-kubernetes-network-engineer-ckne).

## What you will learn

**LLM traffic.** Route requests to large language models by model name with Agent Router (formerly Envoy AI Gateway), and balance them over model servers with the Gateway API Inference Extension.

- LLM Traffic And Model-Based Routing
- Inference-Aware Load Balancing

**Routing to expose networks.** Give a Gateway or a Service an address, announce it on the local network or over BGP, and serve an Ingress with Cilium.

- Exposing A Gateway With Cilium
- Addresses For Services: LB IPAM And L2 Announcements
- BGP Routing With The Cilium BGP Control Plane
- Ingress With Cilium And The Move To Gateway API

**Egress gateways.** Send the traffic of chosen pods out of the cluster through one node, with a source address that a firewall can trust.

- A Stable Source Address With An Egress Gateway
- Selecting Pods, Destinations And Gateways, And What Can Fail

**Cross-cluster services.** Connect clusters with Cilium Cluster Mesh, share and fail over Services, and export them with the Multi-Cluster Services API.

- Connecting Clusters And Discovering Global Services
- Failover, Affinity And Shared Services
- Multi-Cluster Services API

## How the course works

- **Reading pages** explain one idea at a time, with real commands and output.
- **Playgrounds** are private, ungraded environments for following along. They run on kind (Kubernetes in Docker) with Cilium as the network plugin; the cross-cluster modules start two connected clusters.
- **Labs** give you an exam-style task in a fresh environment and grade the result. Each section ends with a longer capstone lab.
- **Knowledge checks** close each module with a short quiz.

You start playgrounds and labs with the `astrona` CLI, and work in a browser workspace with a terminal ready to use.

## Contributing

Found a mistake or want to improve something? See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Created by Astrona.io. Course content is licensed under [CC BY-NC-SA 4.0](LICENSE-CONTENT), and code under [AGPL v3](LICENSE). See [NOTICE](NOTICE) for details.
