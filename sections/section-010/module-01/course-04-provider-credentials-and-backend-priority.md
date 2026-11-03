---
draft: true
exam_objectives:
- Optimizing LLM Traffic
---
# Provider Credentials And Backend Priority

Many LLM services outside your cluster need an API key, and any one provider can be slow or unavailable. A gateway that sits in front of the models can hold the keys itself and can send traffic to a second backend when the first one fails. This part shows the objects for both: the `BackendSecurityPolicy` for credentials, and the `weight` and `priority` fields of a backend reference for balance and failover.

## Why the gateway holds the credentials

If every application keeps its own provider key, a key leaks in many places and rotating it means changing many applications. With the gateway in the path, the clients send requests without a key. The gateway adds the key before it forwards the request. Only the gateway namespace needs access to the Secret (a Kubernetes object that stores sensitive data such as a key).

The `BackendSecurityPolicy` object describes the credential for one or more `AIServiceBackend` objects. Its `type` field chooses how the credential is built. The type `APIKey` sends a key from a Secret in the `Authorization` header. Other types cover cloud-specific schemes, such as AWS credentials for Amazon Bedrock and Azure or Google Cloud credentials. The type must fit the schema of the backend.

## Add a key to a backend

The playground has a Secret that holds a key for the large model. Look at it, then create the policy.

<!-- astrona:playground:renew -->

```sh
kubectl -n starfleet get aiservicebackend
kubectl -n starfleet get secrets
```

Save this as `backendsecuritypolicy-model-large.yaml`:

```yaml
apiVersion: aigateway.envoyproxy.io/v1beta1
kind: BackendSecurityPolicy
metadata:
  name: model-large-key
  namespace: starfleet
spec:
  type: APIKey
  apiKey:
    secretRef:
      name: model-large-key
  targetRefs:
  - group: aigateway.envoyproxy.io
    kind: AIServiceBackend
    name: model-large
```

Apply it:

```sh
kubectl apply -f backendsecuritypolicy-model-large.yaml
```

The `secretRef` names a Secret in the same namespace as the policy. The `targetRefs` field says which backends use the credential. After the policy exists, the gateway adds the key to each request that goes to `model-large`. The simulated server in the playground does not check keys, so you cannot see a rejection. A real provider returns `401` when the key is missing or wrong.

## Weights between backends

A rule in an `AIGatewayRoute` can list more than one backend. Each entry in `backendRefs` has a `weight`. The weight is a share: two backends with weights 3 and 1 receive about 75 percent and 25 percent of the requests for the rule. The default weight is 1.

```yaml
    backendRefs:
    - name: model-large
      weight: 3
    - name: model-large-eu
      weight: 1
```

Weights suit two cases: sending a small share of traffic to a new backend to test it, and spreading load over equal providers. They do not react to a failure by themselves. A backend with a weight keeps receiving its share while it fails, unless a health check removes it.

## Priority for failover

The field `priority` makes a backend a fallback. A backend with priority 0 is the first choice. A backend with priority 1 receives traffic only when the backends at priority 0 are unhealthy. Envoy decides health from the outlier and active health checks that apply to the backend.

Here is a rule with a primary and a fallback:

```yaml
    backendRefs:
    - name: model-large
      priority: 0
    - name: model-large-backup
      priority: 1
```

Use priority when the second backend costs more, is slower or is another provider, and you want it used only when needed. You can combine both fields: weights share the load among backends of the same priority.

```mermaid
flowchart TB
    R["rule: starfleet-large"] -->|"priority 0"| A["model-large"]
    R -->|"priority 1"| B["model-large-backup"]
```

The diagram shows that the fallback receives requests only when the backend at priority 0 cannot.

## Rename the model for a backend

Two providers often use different names for the same model. The field `modelNameOverride` of a backend reference replaces the `model` value in the request body before it goes to that backend. A client always sends `starfleet-large`, and the gateway sends the provider-specific name. This keeps the client contract stable when you change provider.

## What to remember

A `BackendSecurityPolicy` of type `APIKey` takes a key from a Secret and attaches it to requests for the backends in `targetRefs`, so clients never hold the key. Backend references in a rule take a `weight` to share load and a `priority` to define a fallback that is used only when the primary is unhealthy. The `modelNameOverride` field maps one client-facing model name to different provider names. Together with token limits, these objects make the gateway a single controlled entry point to the models. The next topic leaves the gateway and looks at how a request is balanced over pods that run a model inside the cluster.

## Common pitfalls

> [!WARNING]
> A `BackendSecurityPolicy` in another namespace than its Secret cannot read it. A `type` that does not match the backend schema is rejected or sends the wrong header. A fallback with priority 1 gives no protection when no health check marks the primary as unhealthy. Do not put keys in the `AIServiceBackend` or the route, only in a Secret.
