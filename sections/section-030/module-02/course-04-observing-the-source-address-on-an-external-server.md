---
draft: true
exam_objectives:
- Configuring Egress Gateways for Cluster Exit Traffic
---
# Observing The Source Address On An External Server

The table of the agent shows what Cilium intends to do. It does not show what the destination sees. The proof is a server outside the cluster that logs the source address of every connection. This part starts such a server next to the kind nodes, sends requests with and without the gateway policy, and compares the addresses in its log.

## An outside server

In kind, each node is a container on a container network. A container that runs on the same network, but is not a Kubernetes node, is outside the cluster. Its log shows the address that each client used. This exercise assumes that the container engine is Docker and the network is named `kind`, which is the default for kind.

Start a web server that writes an access log, and find its address.

<!-- astrona:playground:renew -->

```sh
docker run -d --name outside-web --network kind nginx:1.27
docker inspect -f '{{ .NetworkSettings.Networks.kind.IPAddress }}' outside-web
```

The second command prints the address of the server. Call it `<OUTSIDE>` in the next steps. It is in the same network as the nodes, so no router sits between them. The gateway policy must use the same address as its destination.

## Request without a policy

First send a request from `shuttle` and read the access log. No egress policy exists yet, so the request leaves with the address of the node that runs `shuttle`.

```sh
OUTSIDE=$(docker inspect -f '{{ .NetworkSettings.Networks.kind.IPAddress }}' outside-web)
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null http://$OUTSIDE/
docker logs outside-web --tail 1
kubectl get nodes -o wide
```

The first field of the log line is the client address. It must equal the internal address of the node of `shuttle`, which `kubectl get nodes -o wide` shows. This is masquerading, which the earlier parts described.

## Request with the gateway policy

Save this as `egress-policy-outside.yaml`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata:
  name: shuttle-outside
spec:
  selectors:
  - podSelector:
      matchLabels:
        app: shuttle
        io.kubernetes.pod.namespace: starfleet
  destinationCIDRs:
  - <OUTSIDE>/32
  egressGateway:
    nodeSelector:
      matchLabels:
        egress-node: "true"
    interface: eth0
```

Replace `<OUTSIDE>` with the address that `docker inspect` printed. Apply it:

```sh
kubectl apply -f egress-policy-outside.yaml
```

Then send the request again and read the log:

```sh
sleep 10
kubectl -n starfleet exec shuttle -- curl -s -o /dev/null http://$OUTSIDE/
docker logs outside-web --tail 1
```

The client address in the new line must be the address of the gateway node, not the node of `shuttle`. Request from the Pod `decoy` for comparison. Its line shows the address of its own node, because the policy does not select it.

```sh
kubectl -n starfleet exec decoy -- curl -s -o /dev/null http://$OUTSIDE/
docker logs outside-web --tail 1
```

## Why this test is stronger

The table says that an entry exists. The log says what the destination received. The two can differ, for example when the interface name is wrong or when the gateway node cannot reach the destination network. A passing table with a failing log points at the gateway node, not at the policy.

When you finish, remove the test server so that it does not keep running:

```sh
docker rm -f outside-web
```

## What to remember

The proof of an egress gateway is the source address that a server outside the cluster records. Run a server on the node network, call it from a selected Pod and from an unselected one, and compare the addresses in its access log. Without the policy the log shows the node of the Pod, and with the policy it shows the gateway node. This check complements the table in the agent, which shows only the intent of Cilium.

## Common pitfalls

> [!WARNING]
> A server that sits behind a proxy or load balancer logs the address of the proxy, not of the client. Using a `docker` network name other than `kind` makes the `inspect` command return nothing. Start the test server after the policy is ready, or wait a few seconds, because the agent needs time to write the table.
