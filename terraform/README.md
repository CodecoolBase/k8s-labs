# Create your EKS lab cluster

This setup creates an EKS control plane, two EC2 workers in a dedicated VPC, CoreDNS, and the networking add-ons. It enables NetworkPolicy enforcement for Week 1. It doesn't deploy the lab apps or create a public load balancer.

The workers use public subnets for outbound access so the lab doesn't need a NAT gateway. The Kubernetes API is accessible inside the VPC and from the single public IPv4 address you enter. This is a short-lived lab, not a production design. AWS charges for the cluster, workers, and related resources while they're running.

You'll need Terraform 1.10 or later, AWS CLI v2, and `kubectl`. Use the assigned AWS lab account and a role allowed to create and delete EKS, EC2 networking, and IAM resources. Use the same AWS role for Terraform and `kubectl`: EKS gives that cluster creator Kubernetes admin access. Don't use a personal or production account.

## Create the cluster

Run these commands from the pack's `terraform/` directory.

1. **Check your AWS identity.** Compare the account and role in the output with the ones assigned for your lab. Stop if either differs.

   ```sh
   aws sts get-caller-identity
   ```

2. **Create your local settings file.** The example values won't work as-is. Copy the file, then edit `terraform.tfvars`: enter your assigned region and account ID, choose a unique cluster name, and replace the example public IP with the IPv4 address your terminal connects from, followed by `/32`. If you use a VPN, get the public IP while connected to that VPN.

   ```sh
   cp terraform.tfvars.example terraform.tfvars
   ```

3. **Install the Terraform provider.** `init` prepares this directory and downloads the AWS provider. Keep the generated lock file. Keep your settings and Terraform state local; don't commit or share them.

   ```sh
   terraform init
   ```

4. **Review the proposed infrastructure.** This saves a plan without creating resources. Look for a new VPC, an EKS cluster, and its worker group. Terraform refuses to use a different account from the one you configured.

   ```sh
   terraform plan -out=lab.tfplan
   ```

5. **Create the resources in the reviewed plan.** This starts AWS billing. The cluster and workers can take several minutes to come up.

   ```sh
   terraform apply lab.tfplan
   ```

## Connect and check the cluster

1. **Get your exact connection command.** The output contains your cluster name and region. Copy the printed command and run it. It adds the new context to your kubeconfig and selects it; it does not create another cluster.

   ```sh
   terraform output -raw kubeconfig_command
   ```

2. **Check where `kubectl` will send commands.** Expect the cluster name you entered in `terraform.tfvars`.

   ```sh
   kubectl config current-context
   ```

3. **Check both workers.** Expect two nodes with status `Ready`. If the request times out, confirm your current public IPv4 still matches `public_access_cidr`. If it changed, update the file and review a new plan before applying it.

   ```sh
   kubectl get nodes
   ```

4. **Check that the NetworkPolicy agent is ready.** The VPC CNI runs as the `aws-node` DaemonSet. Wait for its rollout before trying the labs.

   ```sh
   kubectl -n kube-system rollout status daemonset/aws-node --timeout=2m
   ```

5. **Check that the agent is part of `aws-node`.** Look for `aws-eks-nodeagent` in the printed container names. Lab 6 will verify enforcement with real requests.

   ```sh
   kubectl -n kube-system get daemonset aws-node -o jsonpath='{.spec.template.spec.containers[*].name}{"\n"}'
   ```

Continue with [Week 1 Setup](../week-1/README.md#setup).

## Destroy the lab cluster

Run this from the same `terraform/` directory, with the same AWS role, settings, and state. Check the proposed deletions before approving. Confirm that it finishes successfully before ending the session. Deleting a Kubernetes namespace or turning off your laptop doesn't stop AWS billing.

```sh
terraform destroy
```
