---
draft: true
exam_objectives:
- Implementing Routing to Expose Networks
---
# Serve HTTPS And Redirect HTTP On A Gateway: Solution

Connect to the cluster first. A kubeconfig is the file that tells `kubectl` which cluster and credentials to use.

```sh
export KUBECONFIG="$(astrona kubeconfig ats-085-lab-020-01-02)"
```

## Step 1: Read the start state

```sh
kubectl -n starfleet get gateway starfleet-gateway
kubectl -n starfleet get secret scout-tls
```

The Gateway has one listener, and the Secret has the type `kubernetes.io/tls`.

## Step 2: Add the HTTPS listener

Save this as `gateway-starfleet.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: starfleet-gateway
  namespace: starfleet
spec:
  gatewayClassName: cilium
  listeners:
  - name: http
    protocol: HTTP
    port: 80
    allowedRoutes:
      namespaces:
        from: Same
  - name: https
    protocol: HTTPS
    port: 443
    hostname: scout.starfleet.test
    tls:
      mode: Terminate
      certificateRefs:
      - kind: Secret
        name: scout-tls
    allowedRoutes:
      namespaces:
        from: Same
```

Apply it:

```sh
kubectl apply -f gateway-starfleet.yaml
```

## Step 3: Add the two routes

Save this as `httproute-scout-https.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-https
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
    sectionName: https
  hostnames:
  - scout.starfleet.test
  rules:
  - backendRefs:
    - name: scout-v1
      port: 80
```

Save this as `httproute-scout-redirect.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: scout-redirect
  namespace: starfleet
spec:
  parentRefs:
  - name: starfleet-gateway
    sectionName: http
  hostnames:
  - scout.starfleet.test
  rules:
  - filters:
    - type: RequestRedirect
      requestRedirect:
        scheme: https
        statusCode: 301
```

Apply them:

```sh
kubectl apply -f httproute-scout-https.yaml
kubectl apply -f httproute-scout-redirect.yaml
```

## Step 4: Check

```sh
GATEWAY_ADDRESS=$(kubectl -n starfleet get gateway starfleet-gateway -o jsonpath='{.status.addresses[0].value}')
kubectl -n starfleet exec shuttle -- curl -sk --resolve scout.starfleet.test:443:$GATEWAY_ADDRESS https://scout.starfleet.test/
kubectl -n starfleet exec shuttle -- curl -s -i -H 'Host: scout.starfleet.test' http://$GATEWAY_ADDRESS/
```

The first request is answered by `scout v1`. The second shows the status `301` and a `Location` header that starts with `https://`. The proxy needs a few seconds to load the new listener.

Submit with `astrona submit -c sections/section-020/module-01/labs/lab-02`, then remove the environment with `astrona destroy ats-085-lab-020-01-02`.

## Common pitfalls

> [!WARNING]
> A route without `sectionName` attaches to every listener whose hostname matches. The Secret must be in the namespace of the Gateway, or a `ReferenceGrant` must allow it. A redirect rule needs no backend.
