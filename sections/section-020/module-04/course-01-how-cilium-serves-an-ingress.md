---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# How Cilium Serves An Ingress

An Ingress object is only a description of rules. Something must read the rules and move packets. This part shows what that component is in Cilium, which setting turns it on, and which objects appear when you create an Ingress, so you know where to look when a request does not arrive.

## The object and its controller

An Ingress is a Kubernetes object that maps host names and paths to Services. An IngressClass is an object that names the controller that handles an Ingress. An Ingress chooses its class with `spec.ingressClassName`. Cilium installs an IngressClass named `cilium` when the controller is on.

The Cilium operator watches the Ingress objects of the class `cilium`. For each one it creates the resources that the Cilium Envoy proxy needs. Envoy is the proxy that runs in the Cilium agent on every node and routes the requests at layer 7, the application layer. The operator does not run a separate proxy Deployment.

## What Cilium needs

The controller is off by default. It needs kube-proxy replacement. The Helm values are:

```yaml
ingressController:
  enabled: true
  loadbalancerMode: dedicated
kubeProxyReplacement: true
```

The value `loadbalancerMode` sets the default for new Ingresses: `dedicated` creates a LoadBalancer Service for each Ingress, and `shared` uses one LoadBalancer Service for all Ingresses. The playground uses `dedicated`. An annotation on an Ingress can override the mode.

Check the class and the setting in the playground.

<!-- astrona:playground:renew -->

```sh
kubectl get ingressclass
kubectl -n kube-system exec ds/cilium -- cilium-dbg config --all | grep -i EnableIngressController
```

The class `cilium` must exist, and the setting must be `true`.

## Create a first Ingress

Save this as `ingress-scout.yaml`:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: scout
  namespace: starfleet
spec:
  ingressClassName: cilium
  rules:
  - http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: scout-v1
            port:
              number: 80
```

Apply it:

```sh
kubectl apply -f ingress-scout.yaml
```

Then check what Cilium created:

```sh
kubectl -n starfleet get ingress scout
kubectl -n starfleet get svc
kubectl -n starfleet get endpoints
```

The Ingress shows an address after some seconds. The operator created a Service of the type `LoadBalancer`. Its name starts with `cilium-ingress-` and ends with the name of the Ingress. The pool gave it an address from the range, and the Ingress shows that address. An Endpoints object for the Service exists too, although it has no Pods: the Envoy proxy answers on the node, so the Service only provides the address and the ports.

## Send a request

Read the address and send a request from the client Pod:

```sh
INGRESS_ADDRESS=$(kubectl -n starfleet get ingress scout -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
kubectl -n starfleet exec shuttle -- curl -s http://$INGRESS_ADDRESS/
```

The answer is `scout v1`. The request reached the node, the Envoy proxy matched the path `/` and sent the request to the Service `scout-v1`.

```mermaid
flowchart TB
    C["client"] -->|"LoadBalancer address"| S["Service: cilium-ingress-scout"]
    S --> E["Cilium Envoy on the node"]
    E -->|"path /"| B["Service: scout-v1"]
```

The diagram shows that the generated Service gives the address, and the Envoy proxy in the agent routes the request.

## Where to look when it fails

- The Ingress has no address: the generated Service is pending. Check the pool and the Service events.
- The address exists but requests time out: the address is not announced or routed. Check layer 2 announcements or BGP.
- Requests return `404`: no rule matched. Check the host and path in the rules and the `pathType`.
- Requests return `503`: the backend Service has no ready Pods.

## What to remember

An Ingress describes rules, and the class `cilium` tells the Cilium operator to serve it. The controller needs `ingressController.enabled` and kube-proxy replacement. The operator creates a LoadBalancer Service named `cilium-ingress-<name>` for a dedicated Ingress, and the Cilium Envoy proxy on each node routes the requests. The next question is how to write rules for several hosts and paths.

## Common pitfalls

> [!WARNING]
> An Ingress without `ingressClassName` is ignored by Cilium unless it is the default class. The generated Service stays pending when no pool matches it. Changing the load balancer mode on an existing Ingress creates a new Service with a new address.
