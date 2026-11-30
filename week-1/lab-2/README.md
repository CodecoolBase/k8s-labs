# Lab 2 · Change the caller's port, not the app's

[Week 1 overview](../README.md)

## Two ports are involved in one request

In Lab 1, you called `http://backend:8080/hostname`. Now suppose another client expects a URL with no port written in it, such as `http://backend-http/hostname`. For HTTP, that means the client will connect on port `80`.

The app inside the backend Pod still listens on `8080`. You can't make it listen on `80` by changing the client URL. If Kubernetes sends the connection to the Pod's port `80`, no server is waiting there.

## Which port should you change?

A Service has two settings for this. The **Service port** is where the caller connects. The **target port** is where the app listens inside the Pod. The values can differ: the caller uses `80`, and Kubernetes forwards the connection to `8080`.

## Real-world example

Other apps send billing requests to `http://billing`. With no port in the URL, each caller connects on port `80`. The billing app used to listen on that port too.

The team releases a new image that listens on `8080`. The Pods are running and the Service name still resolves. Requests fail because the Service still forwards them to port `80` on those Pods.

The team changes the target port to `8080` and leaves the Service port at `80`. The callers can keep using the same URL.

## What you'll compare

Create a temporary Service and deliberately set both ports to `80`. Try the request, then inspect the Service to see where it sent the connection. Fix only the target port and retry the exact same URL. The request should now return a backend Pod name, without rebuilding or restarting the backend. The original Service stays in place for Lab 3.

## Before Lab 2

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · backend Service"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend:8080"]
                subgraph Worker1["EC2 worker 1"]
                    Client["Pod · test-client"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend · listens on 8080"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. defines Service address .-> DP
    Client --> Service --> Backend
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## After fixing the temporary Service

This shows the corrected route. The first request uses the wrong target port and fails.

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · Service port mapping"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend-http:80"]
                subgraph Worker1["EC2 worker 1"]
                    Client["Pod · test-client"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend · listens on 8080"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. defines port and targetPort .-> DP
    Client -->|port 80| Service
    Service -->|targetPort 8080| Backend
    classDef change fill:#d1fae5,stroke:#047857,color:#064e3b
    class Service change
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## Try a second port mapping

1. **Create a Service with the wrong target port.** `--port=80` is right for the client. Set `--target-port=80` too, even though the backend listens on `8080`, so you can see what a mismatch looks like.

   ```sh
   kubectl -n k8s-lab expose deployment backend --name=backend-http \
     --port=80 --target-port=80
   ```

2. **Try the URL.** Without a port in the URL, `wget` connects on `80`. Expect an error or timeout, not a backend Pod name. The Service exists, but it points at a port where the backend isn't listening.

   ```sh
   kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 http://backend-http/hostname
   ```

3. **Find the mismatch.** In `describe svc`, `Port` is correct but `TargetPort` is `80`. The Service can select the right Pod and still send the connection to the wrong port.

   ```sh
   kubectl -n k8s-lab describe svc backend-http
   ```

4. **Fix only the destination port.** This JSON patch replaces `targetPort` in the Service's one port entry. It leaves the client's port and the backend untouched.

   ```sh
   kubectl -n k8s-lab patch svc backend-http --type=json \
     -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
   ```

5. **Retry the exact same URL.** Expect the backend Pod name this time. If the change doesn't take effect immediately, give the Service and its endpoints a moment to update.

   ```sh
   kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 http://backend-http/hostname
   ```

6. **Remove the test route.** Delete `backend-http` only. The original `backend` Service stays in place for the frontend.

   ```sh
   kubectl -n k8s-lab delete svc backend-http
   ```

## Check your result

- The request failed with `targetPort: 80`, even though the Service selected the backend Pod.
- The same URL worked after changing only `targetPort` to `8080`. You didn't need to restart the app or change the client's URL.

**Explain it back:** If a later version of the backend listens on `9090` and callers must keep the same URL, which port would you change?

Official docs: [Service port definitions](https://kubernetes.io/docs/concepts/services-networking/service/#port-definitions).

[Next: Lab 3](../lab-3/README.md)
