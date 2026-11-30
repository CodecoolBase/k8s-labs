# Lab 4 · Verify that a configuration change took effect

[Week 1 overview](../README.md)

## Real-world example

A shop is replacing the API that checkout uses to check stock. During the switch, the team keeps the old API running alongside the new one.

You put the new URL in the checkout ConfigMap, then place a test order. The order goes through. You're about to shut down the old API.

The test order doesn't tell you which API checkout used. The running Pods could still have the old URL. If you shut down the old API while checkout is still calling it, the next customer may be unable to place an order.

Before shutting down the old API, check that checkout has picked up the new URL. Then place another test order to make sure checkout works with it.

## What changes when you edit the ConfigMap?

The ConfigMap holds the URL Kubernetes should give the frontend. When the container starts, Kubernetes copies that URL into an environment variable called `BACKEND_URL`. nginx uses the value to decide where to forward requests.

Editing the ConfigMap changes the stored URL. It doesn't change the environment of the container that's already running. A replacement container can start with the new value.

## How you'll test it without removing either address

You'll give the same backend a second Service name, `backend-alt`. Both Service names stay in place throughout the lab. That way, you can see how a successful request could hide the fact that the frontend is still using the old address.

After you edit the ConfigMap, you'll read `BACKEND_URL` from inside the running frontend. Then you'll replace the frontend Pod and read the value again.

You're done when you have two pieces of evidence: the new frontend shows `http://backend-alt:8080` in its environment, and a request through it still reaches the backend. You won't remove the old Service in this lab.

## Before Lab 4

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · ConfigMap points to backend"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend:8080"]
                subgraph Worker1["EC2 worker 1"]
                    Frontend["Original frontend Pod"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · backend"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. frontend reads URL at startup .-> DP
    Frontend --> Service --> Backend
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## After Lab 4

The ConfigMap changes first. The original Pod keeps its old value until the Deployment replaces it.

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · ConfigMap points to backend-alt"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend-alt:8080"]
                subgraph Worker1["EC2 worker 1"]
                    Frontend["Replacement frontend Pod"]
                end
                subgraph Workers["EC2 worker N"]
                    Backend["Pod · same backend"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. replacement frontend reads new URL .-> DP
    Frontend --> Service --> Backend
    classDef change fill:#d1fae5,stroke:#047857,color:#064e3b
    class API,Frontend,Service change
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## Change the setting and watch when it takes effect

1. **Give the backend a second address.** `backend-alt` selects the same Pods as `backend`. It stands in for the new address in a migration, without needing a second app.

   ```sh
   kubectl -n k8s-lab expose deployment backend --name=backend-alt \
     --port=8080 --target-port=8080
   ```

2. **Change the stored URL.** `patch --type=merge` merges the JSON passed with `-p` into the existing ConfigMap.

   ```sh
   kubectl -n k8s-lab patch configmap frontend-settings --type=merge \
     -p '{"data":{"BACKEND_URL":"http://backend-alt:8080"}}'
   ```

3. **Test whether editing the ConfigMap was enough.** Someone looking only at the ConfigMap might mark the change complete. `printenv` checks the running container instead. Look for the old URL even though you just stored the new one.

   ```sh
   kubectl -n k8s-lab exec deploy/frontend -- printenv BACKEND_URL
   ```

4. **Replace the frontend Pod.** `rollout restart` makes the Deployment create a replacement from the same image.

   ```sh
   kubectl -n k8s-lab rollout restart deploy/frontend
   ```

5. **Wait for the restart.** Check that the rollout finished before reading the value again.

   ```sh
   kubectl -n k8s-lab rollout status deploy/frontend --timeout=2m
   ```

6. **Read the replacement's value.** Use the same check so you can compare the old value and the new one.

   ```sh
   kubectl -n k8s-lab exec deploy/frontend -- printenv BACKEND_URL
   ```

7. **Retest the proxy.** Now that you know which URL the container got, verify it still forwards requests.

   ```sh
   kubectl -n k8s-lab exec deploy/frontend -- wget -qO- -T 5 http://127.0.0.1/hostname
   ```

## Check your result

- Before the restart, the existing Pod printed `http://backend:8080`.
- After the restart, the new Pod printed `http://backend-alt:8080` and the request through nginx still returned a backend Pod name. Keep this URL for the next lab.

**Explain it back:** After editing the ConfigMap, a request still works. Why isn't that enough to tell you it's safe to remove the old backend address?

Official docs: [Update a ConfigMap used as environment variables](https://kubernetes.io/docs/tutorials/configuration/updating-configuration-via-a-configmap/#update-environment-variables-of-a-pod-via-a-configmap).

[Next: Lab 5](../lab-5/README.md)
