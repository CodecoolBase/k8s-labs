# Lab 6 · Allow the frontend and block direct calls from the test Pod

[Week 1 overview](../README.md) · Run the commands from this lab folder.

## Keep one path open and close the other

In Lab 5, nginx reached the backend, and `test-client` reached it directly. The first path is how the app works. The second path is what you want to block.

The frontend still needs the backend's Service name. Deleting the Service would break the frontend too. Leave the name alone and restrict which Pods can connect to the backend.

## Put the rule on the destination

A **NetworkPolicy** names the Pods it applies to. This policy selects the backend Pods because they're the destination you want to protect. It controls *ingress*, which here means connections coming into those Pods. The allow rule will use the frontend Pods' label to tell Kubernetes which connections to accept.

## Real-world example

The orders team needs to stop a reporting job from calling its API directly. It applies a rule that denies all incoming connections to the API Pods. The reporting job can no longer connect.

Now customers can't see their orders either. The storefront needs to call that same API, and the rule blocks it too.

The team changes the rule to allow the storefront Pods. It tries both requests again. The storefront should be able to load orders, and the reporting job should still be unable to connect.

## Why blocking everything isn't enough

First, apply a rule that allows no incoming connections to the backend. The unrelated caller is blocked, but so is nginx. The frontend can still be running while requests through it fail because it can't reach the backend.

Then update the rule to allow the frontend. Repeat the same requests you used in Lab 5. You're looking for two separate results: the frontend request works again, and the direct request from `test-client` fails. A failed direct request alone would also pass under the rule that broke the app.

## Before Lab 6

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · no lab NetworkPolicy"]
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
    Frontend --> Service
    Client --> Service
    Service --> Backend
    API ~~~ DP
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## After Lab 6

The Service address is unchanged. The policy filters traffic at the backend Pod.

```mermaid
%%{init: {"theme":"base","themeVariables":{"primaryColor":"#e0edff","primaryTextColor":"#172554","primaryBorderColor":"#2563eb","clusterBkg":"#f3f6fb","clusterBorder":"#64748b","lineColor":"#475569"}}}%%
flowchart TB
    subgraph AWS["AWS Cloud"]
        subgraph EKS["Amazon EKS cluster"]
            subgraph CP["Control plane · managed by AWS"]
                API["Kubernetes API · ingress NetworkPolicy"]
            end
            subgraph DP["Data plane · your lab VPC"]
                direction LR
                Worker2["EC2 worker 2"]
                Service["Virtual address · backend-alt:8080"]
                Blocked["Connection times out"]
                subgraph Worker1["EC2 worker 1"]
                    Frontend["Pod · frontend · app: frontend"]
                    Client["Pod · test-client"]
                end
                subgraph Workers["EC2 worker N"]
                    Filter{"Backend ingress filter · VPC CNI"}
                    Backend["Pod · backend · app: backend"]
                end
                style Worker1 fill:#f0f3f8,stroke:#64748b
            end
        end
    end
    API -. VPC CNI enforces policy on workers .-> DP
    Frontend --> Service
    Client --> Service
    Service --> Filter
    Filter -->|frontend traffic allowed| Backend
    Filter -. test-client traffic blocked .-> Blocked
    classDef change fill:#d1fae5,stroke:#047857,color:#064e3b
    classDef denied fill:#fee2e2,stroke:#b91c1c,color:#7f1d1d
    class API,Filter change
    class Blocked denied
    Worker1 ~~~ Worker2 ~~~ Workers
    style Worker2 fill:#f0f3f8,stroke:#64748b
    style AWS fill:#fff4df,stroke:#b45309
    style EKS fill:#e8f1ff,stroke:#2563eb
    style CP fill:#f2e9ff,stroke:#7c3aed
    style DP fill:#e3f6f3,stroke:#0f766e
    style Workers fill:#f0f3f8,stroke:#64748b
```

## Try a blanket deny, then allow the required caller

1. **Deny all incoming connections to the backend Pods.** The [deny-all manifest](backend-deny-all.yaml) selects the backend. `policyTypes: [Ingress]` enables inbound isolation, and `ingress: []` allows no incoming connections under this rule.

   ```sh
   kubectl -n k8s-lab apply -f backend-deny-all.yaml
   ```

2. **Check what the blanket deny breaks.** Repeat the successful frontend request from Lab 5. Expect it to time out or return a proxy error: nginx is still running, but it can't connect to the backend. If the call still works, give EKS a moment to enforce the policy and retry before proceeding.

   ```sh
   kubectl -n k8s-lab exec deploy/frontend -- wget -qO- -T 5 http://127.0.0.1/hostname
   ```

3. **Update the same policy to allow the frontend.** The [replacement manifest](backend-from-frontend.yaml) updates the existing policy by name. The top-level `podSelector` still picks the backend. The nested `from` selector allows frontend Pods in this namespace, and `ports` limits the allowance to TCP `8080`.

   ```sh
   kubectl -n k8s-lab apply -f backend-from-frontend.yaml
   ```

4. **Retry the frontend.** The request that failed under the blanket deny should now work.

   ```sh
   kubectl -n k8s-lab exec deploy/frontend -- wget -qO- -T 5 http://127.0.0.1/hostname
   ```

5. **Retest the direct call.** Use the exact request that succeeded from `test-client` in Lab 5. Make sure restoring the frontend didn't reopen direct access.

   ```sh
   kubectl -n k8s-lab exec test-client -- wget -qO- -T 5 http://backend-alt:8080/hostname
   ```

## Check your result

- The frontend failed under the blanket deny. It prints a backend Pod name again after you allow it.
- The direct request from `test-client` times out. If both fail, check which source labels the rule allows. If both still succeed, check the backend selector and confirm EKS is enforcing NetworkPolicy.

**Explain it back:** Why do you need the successful frontend request as well as the failed direct request to show the change worked?

Official docs: [Ingress isolation and NetworkPolicy selectors](https://kubernetes.io/docs/concepts/services-networking/network-policies/#the-two-sorts-of-pod-isolation).

**When you're done, [destroy your EKS cluster](../../terraform/README.md#destroy-the-lab-cluster).** Run this from the pack's `terraform/` directory with the same AWS role, settings, and state you used to create it. Check that the plan only removes your lab stack before approving.

```sh
terraform destroy
```
