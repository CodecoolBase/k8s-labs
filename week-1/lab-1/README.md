# Lab 1 · Give callers a stable backend address

[Week 1 overview](../README.md)

## Why a working Pod IP isn't enough

Setup started two Pods. The `backend` Pod runs a small web server. Ask for `/hostname` and the server replies with the name of the Pod that handled the request.

The frontend isn't running yet. For now, run `wget` in the `test-client` Pod. That sends the HTTP request from inside the cluster, just as the frontend will.

## Real-world example

When you place an order, the checkout app asks the inventory app whether the item is in stock. A developer puts the inventory Pod's IP address in the checkout settings. The stock check works.

Later, a new release replaces the inventory Pod. The replacement is healthy, but it has a different IP address. Checkout still calls the old IP and can't check stock.

Give checkout the `inventory` Service name instead. Kubernetes sends requests for that name to the current inventory Pod. Checkout keeps the same URL.

## Give the caller an address it can keep

A Kubernetes Service gives the backend a name: `backend`. The Service's selector matches Pod labels. Kubernetes records the matching Pods' current addresses in an EndpointSlice. The frontend uses the Service name and leaves Kubernetes to keep track of the Pod IPs.

## What you'll compare

Call the backend by Pod IP first. Then create the Service and make the same request using its name. Once both URLs work, replace the backend Pod and try both URLs again.

Compare the Pod names in the responses. Can the same URL reach the replacement Pod? Finding the backend by its Service name is called **service discovery**.

## Before Lab 1

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · backend Deployment"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                subgraph Worker1["EC2 worker 1"]
                    Client["Pod · test-client"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend · no Service yet"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. Deployment maintains backend Pod .-> DP
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## After Lab 1

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · Service and EndpointSlice"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend:8080"]
                subgraph Worker1["EC2 worker 1"]
                    Client["Pod · test-client"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend · app: backend"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. defines Service address and endpoints .-> DP
    Client -->|request by Service name| Service
    Service -->|TCP 8080| Backend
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

## Try the Pod IP first

1. **Save the backend Pod's IP.** The label filter finds the backend Pod. `jsonpath` extracts its IP, and the shell saves it in `OLD_BACKEND_IP`. Keep using this terminal so you can reuse the value after replacing the Pod.

   ```sh
   OLD_BACKEND_IP=$(kubectl -n k8s-lab get pods -l app=backend -o jsonpath='{.items[0].status.podIP}')
   ```

2. **Call the Pod IP.** `kubectl exec` runs `wget` inside `test-client`. The request goes straight to the backend Pod. Expect its name, starting with `backend-`.

   ```sh
   kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 "http://${OLD_BACKEND_IP}:8080/hostname"
   ```

## Add a stable address and replace the Pod

3. **Create the Service.** `expose deployment` creates an internal Service called `backend` and copies the Deployment's selector. The caller connects on port 8080, and the backend listens on the same port.

   ```sh
   kubectl -n k8s-lab expose deployment backend --port=8080 --target-port=8080
   ```

   Expect `service/backend exposed`. The next request checks whether the Service actually reaches the backend.

4. **Call it by name.** `wget` still runs inside `test-client`, where `backend` now resolves to the Service. `-qO-` prints just the response body, and `-T 5` sets a five-second network timeout.

   ```sh
   kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 http://backend:8080/hostname
   ```

5. **Find the Service IP.** `-o wide` shows the Service's `CLUSTER-IP` and selector. You'll compare this IP with the Pod IP in the next step.

   ```sh
   kubectl -n k8s-lab get svc backend -o wide
   ```

6. **Find the original endpoint.** `-l` filters EndpointSlices to this Service. Look in `ENDPOINTS` for the Pod IP you saved in step 1.

   ```sh
   kubectl -n k8s-lab get endpointslice -l kubernetes.io/service-name=backend
   ```

7. **Replace the backend Pod.** `rollout restart` tells the Deployment to start a replacement using the same image. It doesn't change the Service.

   ```sh
   kubectl -n k8s-lab rollout restart deploy/backend
   ```

8. **Wait for the replacement.** `rollout status` waits for the Deployment to finish replacing its replica. Wait for it to report success before retrying the URLs.

   ```sh
   kubectl -n k8s-lab rollout status deploy/backend --timeout=2m
   ```

9. **Retry the saved Pod IP.** Use the same URL as in step 2. Once the old Pod stops, expect a timeout or connection error. If it still answers, wait for it to finish shutting down and retry. A response with a different Pod name means the IP now belongs to another Pod.

   ```sh
   kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 "http://${OLD_BACKEND_IP}:8080/hostname"
   ```

10. **Retry the Service URL.** Use the same URL as in step 4. It should now return the replacement Pod's name. If the request fails just after the rollout, check whether the EndpointSlice lists the new Pod IP yet.

    ```sh
    kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 http://backend:8080/hostname
    ```

## Check your result

- The saved Pod IP worked before the rollout. Once Kubernetes replaced the Pod, that IP was no longer a reliable way to reach the backend.
- The Service URL worked both times. The response showed a different Pod name, but the caller used the same URL.

**Explain it back:** If the backend Pod is replaced, which address can change and which name should the caller keep?

Official docs: [DNS for Services](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/#services) · [EndpointSlices](https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/).

[Next: Lab 2](../lab-2/README.md)
