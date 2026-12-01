# Configuring Egress Gateways for Cluster Exit Traffic

Picture a payment partner that accepts connections only from addresses on its allow list. Your Pod calls the partner, and the call fails on some days but not on others. The reason is the source address. A Pod's traffic leaves the cluster with the address of whatever node the Pod runs on, and the scheduler can put the Pod on any node.

An egress gateway fixes this. You pick one node as the exit point for selected traffic, and the network plugin sends that traffic through it, so the partner always sees the same address. In Cilium this is the CiliumEgressGatewayPolicy: it names the Pods, the destinations and the gateway node, and every Cilium agent turns it into a table it checks for each packet.

In this section, you learn how that path works, how to keep it narrow and how to prove that the right Pods use it.

## What you will learn

- **A Stable Source Address With An Egress Gateway.** Why a node address is a poor identity, which settings switch the egress gateway on, how to write a policy, how excluded destinations and overlapping policies behave, and how a NetworkPolicy works next to an egress policy.
- **Selecting Pods, Destinations And Gateways.** How to narrow a policy by Pod and namespace labels and by destination ranges, how to choose the source address with an interface or a fixed IP, what happens when the gateway node changes or disappears, and how to see the source address from a server outside the cluster.

## How this section works

Each module has its own playground: a private `kind` cluster with Kubernetes v1.37, Cilium 1.21 in place of kube-proxy and the egress gateway switched on. Start it from the first page of the module and keep it running while you read, because the pages have commands to try.

When a page teaches a skill you can be graded on, a lab comes right after it. A lab gives you a short task in a fresh cluster and checks your result. Each module ends with a summary and a short knowledge check, and the section ends with a capstone lab that combines its skills.

## By the end of this section

You will be able to:

- explain why Pod traffic leaves with a node address and when that breaks an allow list;
- write a CiliumEgressGatewayPolicy that selects only the intended Pods in one namespace;
- send one destination range through the gateway and take a smaller range back out with `excludedCIDRs`;
- move the gateway to another node with labels, without editing the policy;
- read the egress table with `cilium-dbg bpf egress list` and tell which Pod uses which gateway.
