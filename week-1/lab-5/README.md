# Lab 5 · Test what “internal” actually means

[Week 1 overview](../README.md)

## Who can use an internal address?

The frontend now sends requests to `backend-alt`. That's a **ClusterIP Service**: it gives callers inside the cluster an address, and this lab hasn't set up a public route to it.

A Service gives a workload an address. It doesn't decide which other workloads should be allowed to use it.

## Real-world example

The orders team runs an API for its storefront. The API has no public address. A teammate takes that to mean only the storefront can call it.

A reporting job runs in the same cluster. It can look up the orders Service. If no network rule blocks the connection, the job can make a request directly to the API, without going through the storefront.

To check whether that path is open, send the request from where the reporting job runs. Looking for a public URL won't answer the question.

## Test the claim before changing anything

Make one request through nginx. That's the path you want to keep working. Then run `wget` from `test-client` and use the backend's Service address directly. Here, `test-client` stands in for an unrelated workload. The second request doesn't pass through nginx.

If both requests return the backend Pod's name, you've shown that the backend is reachable from another Pod even though it has no public URL. You won't add any resources in this lab. In Lab 6, you'll repeat the same two requests to see what the access rule changes.

## State throughout Lab 5

Both callers can reach the internal Service. This lab sends requests without changing any resources.

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · ClusterIP Service"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend-alt:8080"]
                subgraph Worker1["EC2 worker 1"]
                    Frontend["Pod · frontend"]
                    Client["Pod · test-client"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. defines the internal Service address .-> DP
    Frontend --> Service
    Client --> Service
    Service --> Backend
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## Test both paths before changing access

1. **Test the legitimate path.** Call nginx first. This gives you a known-good frontend request to repeat after the policy change.

   ```sh
   kubectl -n k8s-lab exec deploy/frontend -- wget -qO- -T 5 http://127.0.0.1/hostname
   ```

2. **Test the assumption that “internal” means “frontend only.”** Predict what `test-client` will see. Then call `backend-alt` directly from that unrelated Pod. This request never goes through nginx.

   ```sh
   kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 http://backend-alt:8080/hostname
   ```

## Check your result

Both paths print a backend Pod name. If either fails, fix the connection before adding a policy. Otherwise a failed request in Lab 6 won't tell you whether the policy caused it.

**Explain it back:** What does the successful direct call tell you about an internal Service?

Official docs: [ClusterIP Services](https://kubernetes.io/docs/concepts/services-networking/service/#type-clusterip).

[Next: Lab 6](../lab-6/README.md)
