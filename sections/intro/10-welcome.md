# Welcome To The Course

Welcome, and thank you for joining. This course is about one question: how do you decide where traffic goes when one Service and one Ingress are no longer enough? You will route requests to model servers, give gateways fixed addresses, announce those addresses to the network, send outgoing traffic through a known node and share a Service between two clusters. You do all of it on clusters that run on your own machine.

This page tells you who the course is for, what you will be able to do, and how the course works. Read it once before you start.

## Who this course is for

This course is for people who already run workloads on Kubernetes. You should be able to create a pod, a Deployment and a Service with `kubectl`, and read a YAML file without help. The Linux Foundation expects CKNE candidates to have the skills of a Certified Kubernetes Administrator (CKA).

Many readers prepare for the Certified Kubernetes Network Engineer (CKNE) exam from the Cloud Native Computing Foundation (CNCF) and the Linux Foundation. It is an online, proctored, performance-based exam of two hours. You solve tasks on live clusters in a remote Linux desktop, with a terminal and web-based tools. This course covers the Advanced Traffic Management domain, which is worth 20% of the score. Basic Gateway API routing is taught in the Service Networking and DNS course, and TLS certificates for gateways in the Network Security and Policy course. This course uses them and builds on them.

## What you will be able to do

The course follows the official Advanced Traffic Management objectives. When you finish, you will be able to:

- Route requests to model servers by model name, count tokens, and pick a model server with the Gateway API Inference Extension.
- Expose a gateway or a Service with an address from a pool, and announce that address to the network with ARP or BGP.
- Send traffic that leaves the cluster through an egress gateway, so that it has a known source address.
- Share a Service between two clusters with Cilium Cluster Mesh and the Multi-Cluster Services API.

Each of these is a section of the course, and the sections come in this order.

## Words you will see

A few words come back on almost every page. The course uses the real terms, because these are the words you meet in the documentation, in the logs and in the exam.

- **Gateway:** a proxy that receives traffic and forwards it by rule. In the Gateway API it is also the object that describes such a proxy.
- **Ingress and egress:** ingress is traffic that enters a workload or a cluster; egress is traffic that leaves it.
- **Service:** a stable virtual address that forwards to a set of pods.
- **Network plugin:** the component that gives pods their addresses and moves their packets. Most sections use Cilium.
- **Load balancer address:** an address outside the cluster's own ranges that clients use to reach a Service of type `LoadBalancer`.

Each module defines the other terms it needs, such as InferencePool, BGP or global Service, when they first appear.

## The example application

The examples and labs use the same small set of workloads, so you can focus on the traffic and not on a new application each time. The workloads have short names: `bridge`, `scout`, `shuttle` and `probe`. Most of them run in a namespace called `starfleet`, and a second namespace called `outpost` plays the role of another team.

The names have no technical meaning. They are just easy to tell apart in a command or a log line. In a lab, the namespace names get a number at the end, for example `starfleet-085-020-02-01`, so that each lab has its own namespaces.

## How the course is laid out

The course has one section for each objective. Each section starts with a short introduction and a list of what you will learn in it. A section then has several modules, and each module covers one topic. A section ends with a capstone lab, a longer task that combines the skills of the whole section.

A module has four kinds of pages. The landing page lists the goals, what you should know first and the order of the parts. The parts do the real teaching, one idea per part. A graded lab comes right after the part it practises. The summary page closes the module and repeats the key ideas. A knowledge check after the summary lets you test what you remember.

Every module comes with a playground, a private and ungraded practice environment on your machine. Labs run in their own separate environment, so you can try things in the playground without any risk to your lab score. Playgrounds and labs use kind (Kubernetes in Docker), which runs each Kubernetes node as a container. The cross-cluster section starts two kind clusters side by side.

## How to read a page

Each part reads like a short chapter of a book. It opens with the problem it solves, explains how the system works, and then shows it on the playground. You run each command yourself and compare what you see with the page.

When you reach a lab, try to solve the task on your own first. The task tells you what the result must look like, and the platform checks your cluster when you submit. Open the solution only when you are done or truly stuck. You learn the most when you find the answer yourself.

Ready? The next page shows you how to set up your machine for the course.
