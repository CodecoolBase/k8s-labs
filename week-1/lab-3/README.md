# Lab 3 · Configure a frontend without rebuilding its image

[Week 1 overview](../README.md) · Run the commands from this lab folder.

## One frontend image, different backend addresses

So far, `test-client` has called the backend directly. In this lab, nginx is the frontend. A request to nginx for `/hostname` should go on to the backend, and nginx should pass the backend's answer back to the caller.

nginx needs to know where to forward the request. In this cluster the backend address is `http://backend:8080`. Another environment might use a different name. Building a new frontend image just to change that name would make a configuration change into an image release.

## Supply the address when you deploy

A **ConfigMap** stores non-secret settings separately from the image. The frontend Deployment names the ConfigMap it needs. When the frontend container starts, Kubernetes makes the URL available as an environment variable called `BACKEND_URL`. The supplied nginx image uses the value to fill in its routing configuration.

## Real-world example

Before releasing a checkout frontend, the team tests it against a payment API that doesn't charge customers. In production, the frontend calls the real payment API.

The team uses the same image in both environments. Each environment has a ConfigMap with the payment API URL for that environment.

Suppose the team forgets to create the ConfigMap in the test cluster. Kubernetes accepts the Deployment, but the container can't start. The Pod events name the missing ConfigMap. Once the team creates it, Kubernetes can start the container with the same image.

## What happens when the configuration is missing?

Try deploying the frontend before creating that ConfigMap. Kubernetes can accept the Deployment even though it can't start the frontend container with the missing setting. Look at the Pod events to see the difference between “the Deployment exists” and “the app started.”

Then create the missing ConfigMap. You won't edit the image or recreate the Deployment. When you make a request through nginx, look for the backend Pod's name in the response. That's how you'll know the frontend didn't just start; it also reached the backend.

## Before Lab 3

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
                    Client["Pod · test-client · no frontend yet"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend"]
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

## After Lab 3

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · frontend-settings ConfigMap"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend:8080"]
                subgraph Worker1["EC2 worker 1"]
                    Frontend["Pod · frontend (nginx)"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. frontend reads BACKEND_URL at startup .-> DP
    Frontend -->|GET /hostname| Service
    Service --> Backend
    classDef change fill:#d1fae5,stroke:#047857,color:#064e3b
    class API,Frontend change
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## See what happens when configuration is missing

1. **Apply the frontend before creating `frontend-settings`.** Keep the reference in `envFrom`; the missing ConfigMap is the fault you want to observe. `apply -f frontend.yaml` creates the nginx template and Deployment from the [supplied manifest](frontend.yaml). The template leaves `${BACKEND_URL}` for nginx to fill in at startup.

   ```sh
   kubectl -n k8s-lab apply -f frontend.yaml
   ```

2. **Find out why the frontend hasn't started.** `describe pods` shows the container state and events. Wait for an event that says ConfigMap `frontend-settings` wasn't found. If the Pod is still pulling the image, repeat this check once the pull finishes. Don't move on until you see the missing configuration error.

   ```sh
   kubectl -n k8s-lab describe pods -l app=frontend
   ```

3. **Supply the missing URL.** `--from-literal` stores the URL under `BACKEND_URL` in the ConfigMap the Deployment already references. You don't need to rebuild the image or reapply the Deployment.

   ```sh
   kubectl -n k8s-lab create configmap frontend-settings \
     --from-literal=BACKEND_URL=http://backend:8080
   ```

4. **Wait for the frontend.** Kubernetes retries starting the container. Wait for the Deployment to become available before testing nginx.

   ```sh
   kubectl -n k8s-lab rollout status deploy/frontend --timeout=2m
   ```

5. **Test through nginx.** `127.0.0.1` means the frontend Pod here, not your laptop, because `wget` runs inside the Pod. nginx then calls the configured backend.

   ```sh
   kubectl -n k8s-lab exec deploy/frontend -- wget -qO- -T 5 http://127.0.0.1/hostname
   ```

## Check your result

Before you supplied the ConfigMap, the Pod events showed why the container couldn't start. After you added it, the same Deployment started and the request to nginx printed a backend Pod name. If the final request fails, rerun the direct request from Lab 1. If that works, `kubectl -n k8s-lab logs deploy/frontend` shows what nginx reported.

**Explain it back:** If another environment uses a different backend URL, what would you change and what would you reuse?

Official docs: [ConfigMaps as environment variables](https://kubernetes.io/docs/concepts/configuration/configmap/#using-configmaps-as-environment-variables).

[Next: Lab 4](../lab-4/README.md)
