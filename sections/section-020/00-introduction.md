# Implementing Routing to Expose Networks

Picture a Kubernetes cluster in a data centre or on a laptop, with no cloud provider behind it. You create a Service of type `LoadBalancer`, and its external address stays `<pending>` forever. Nothing in Kubernetes itself hands out that address, and nothing tells the network where to send traffic for it.

In a public cloud, the provider's controller does both jobs. Without one, the network plugin can take them over. Cilium, the network plugin used in this section, can hand out addresses from a pool you define (LB IPAM), answer for those addresses on the local network (L2 announcements), tell routers about them (BGP), and run the proxy that serves a Gateway or an Ingress behind them.

The basic Gateway API objects, a Gateway and its HTTPRoutes, are taught in the course on service networking. Here you take them as known and learn how to give them, and plain Services, an address that clients outside the cluster can reach.

## What you will learn

The section moves from the proxy to the network around it:

- **Exposing A Gateway With Cilium.** What Cilium creates for a Gateway, how the Gateway gets its address from a pool, how to ask for a fixed address, and when to run the proxy in the host network instead of behind a `LoadBalancer` Service.
- **Addresses For Services: LB IPAM And L2 Announcements.** Give `LoadBalancer` Services addresses from a pool, choose which Services a pool serves, let two Services share one address, and make one node answer for each address on the local network.
- **BGP Routing With The Cilium BGP Control Plane.** Peer the cluster with a router, advertise Service addresses to it, and read the session and the learned routes on both sides.
- **Ingress With Cilium And The Move To Gateway API.** Serve an Ingress with Cilium, write host and path rules and a default backend, and map an Ingress to Gateway API objects.

## How this section works

Each module has its own playground: a private `kind` cluster that runs Kubernetes v1.37 with Cilium 1.21 in place of kube-proxy. Start it from the first page of the module and keep it running while you read, because the pages have commands to try.

When a page teaches a skill you can be graded on, a lab comes right after it. A lab gives you a short task in a fresh cluster and checks your result. Each module ends with a summary and a short knowledge check, and the section ends with a capstone lab that combines the skills.

## By the end of this section

You will be able to:

- explain why a `LoadBalancer` Service has no address without a provider, and which Cilium object hands one out;
- write a `CiliumLoadBalancerIPPool` that serves only selected Services, and let two Services share one address;
- write a `CiliumL2AnnouncementPolicy` and find the lease that shows which node answers for an address;
- peer the cluster with a BGP router, advertise Service addresses, and prove that the router learned the route;
- give a Gateway an address from a pool and reach it through an HTTPRoute;
- serve an Ingress with Cilium, with host rules, path rules and a default backend.
