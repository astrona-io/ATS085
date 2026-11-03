# Welcome To The Course

This course prepares you for the Advanced Traffic Management domain of the Certified Kubernetes Network Engineer (CKNE) exam. The domain has four objectives: optimizing traffic to large language models (LLMs), routing traffic to expose networks, configuring egress gateways for traffic that leaves the cluster, and service discovery with load balancing across clusters. The exam is under development, so this course is independent practice material and does not simulate the exam.

The course is for people who already know Pods, Deployments, Services and namespaces. After the course you can route requests by model name, expose Services with the Gateway API, give a Service an address from a pool, control and fix the source address of outgoing traffic, and share a Service between two clusters.

## Words the course uses

A gateway is a proxy that receives traffic at the edge of a cluster and forwards it by rule. Ingress means traffic that enters a workload or a cluster. Egress means traffic that leaves it. A Service is a stable virtual address that forwards to a set of pods. A network plugin gives pods their addresses and enforces policy. Each page defines other terms the first time it uses them.

## The example workloads

Examples use the workloads `bridge`, `scout`, `shuttle` and `probe` in the namespaces `starfleet` and `outpost`. The names only label the examples. The explanations use the real technical terms.

## How the course is laid out

Each section covers one objective. A section has two modules, a capstone lab and a knowledge check. Each module has a landing page, two reading parts and a summary. Each module also has a private playground and a graded lab that follows the reading it practises. The course ends with a final knowledge check.

Read each part, run the commands in the playground, then do the lab task before you read its solution. All labs are untested: they passed static checks only and have not been run.
