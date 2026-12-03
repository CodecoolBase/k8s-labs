# Week 1 · Connect and isolate workloads on EKS

You're preparing an internal app for release. Its frontend needs an address for the backend that survives Pod replacement. Different environments need different backend URLs, but they should all use the same frontend image. Finally, the backend should accept direct connections from the frontend, not from unrelated Pods.

Run [Setup](#setup) first, then work through the six labs in order on the same cluster. Each lab has its own guide and any manifests it needs. Follow the numbered steps and check your result before moving on.

1. [Lab 1 · Give callers a stable backend address](lab-1/README.md)
2. [Lab 2 · Change the caller's port, not the app's](lab-2/README.md)
3. [Lab 3 · Configure a frontend without rebuilding its image](lab-3/README.md)
4. [Lab 4 · Verify that a configuration change took effect](lab-4/README.md)
5. [Lab 5 · Test what “internal” actually means](lab-5/README.md)
6. [Lab 6 · Allow the frontend and block direct calls from the test Pod](lab-6/README.md)

[Write your own lab](FORMAT.md)

## If a command is unclear

Give your AI assistant this guide and point it to the lab and step number. Paste just the command you're stuck on, including any lines it continues onto. Ask for an explanation before you run it.

> Explain this one command in the context of the lab. What does each part do, why am I running it at this step, and what should I see afterward? Don't run it or move on to the next step.

## How to read diagram

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                subgraph Worker["EC2 worker"]
                    Pod["Pod"]
                end
                Change["New or changed resource"]
                Blocked["Connection blocked"]
            end
        end
    end
    API -. configuration or management .-> DP
    Pod -->|request traffic| Change
    Pod -. blocked path .-> Blocked
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Worker fill:#f0f3f8,stroke:#64748b
    classDef change fill:#d1fae5,stroke:#047857,color:#064e3b
    classDef denied fill:#fee2e2,stroke:#b91c1c,color:#7f1d1d
    class Change change
    class Blocked denied
```

The labs use `k8s-lab`, the same namespace name for every week. A namespace can span nodes; it isn't a network boundary. Workers **1, 2, …, N** illustrate a larger pool. N is the last worker, not a required node count.

## Setup

First, [create and connect to your EKS lab cluster](../terraform/README.md). The supplied Terraform enables NetworkPolicy enforcement for Lab 6. Once both workers are `Ready`, return here to deploy the lab workloads.

### Before setup

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    Terminal["Your terminal · kubectl"]
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Worker1["EC2 worker 1 · no lab Pods yet"]
                Workers["EC2 worker N · no lab Pods yet"]
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    Terminal -. checks cluster .-> API
    API ~~~ DP
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

### After setup

Setup creates just two lab Pods: `test-client` and `backend`. In this example neither lands on worker 2. That node can still run EKS system Pods or other workloads. Kubernetes decides where the lab Pods actually land.

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    Terminal["Your terminal · kubectl"]
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API and controllers"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                subgraph Worker2["EC2 worker 2"]
                    Idle["No Week 1 Pods placed here in this example"]
                end
                subgraph Worker1["EC2 worker 1"]
                    Client["Pod · test-client"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    Terminal -. creates lab resources .-> API
    API -. controllers and nodes start the lab Pods .-> DP
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

### Start the lab workloads

1. **Check your target.** `current-context` prints the active kubeconfig context. Confirm it refers to your lab cluster before creating anything.

   ```sh
   kubectl config current-context
   ```

2. **Check the workers.** `get nodes` lists where your Pods can run. Your lab nodes should show `Ready`.

   ```sh
   kubectl get nodes
   ```

3. **Create the lab namespace.** This groups your lab resources under `k8s-lab`. The `-n k8s-lab` flag on the following commands selects it.

   ```sh
   kubectl create namespace k8s-lab
   ```

4. **Start the supplied backend.** `agnhost` is a container image the Kubernetes project uses to test clusters. Its `netexec` tool starts an HTTP server on `8080`, and `/hostname` tells you which Pod answered. You get a real response to trace without writing an app.

   ```sh
   kubectl -n k8s-lab create deployment backend \
     --image=registry.k8s.io/e2e-test-images/agnhost:2.53 \
     -- /agnhost netexec --http-port=8080
   ```

5. **Start an independent caller.** BusyBox supplies `wget`. `sleep 36000` keeps the test Pod running so you can send requests from it later.

   ```sh
   kubectl -n k8s-lab run test-client --image=busybox:1.37.0 -- sleep 36000
   ```

6. **Wait for the backend.** `rollout status` waits for the Deployment to report its replica available. Start testing from a running workload.

   ```sh
   kubectl -n k8s-lab rollout status deploy/backend --timeout=2m
   ```

7. **Wait for your caller.** `wait` checks the test Pod's `Ready` condition, with a two-minute limit.

   ```sh
   kubectl -n k8s-lab wait --for=condition=Ready pod/test-client --timeout=2m
   ```

**Checkpoint:** The Deployment rollout succeeds and `test-client` reports `condition met`. If either times out, use the official guide to [inspect Pod status and events](https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/#debugging-pods) before starting Lab 1.

[Start Lab 1](lab-1/README.md)
