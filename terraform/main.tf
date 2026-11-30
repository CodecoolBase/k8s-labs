terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region              = var.region
  allowed_account_ids = [var.aws_account_id]

  default_tags {
    tags = {
      Lab     = "k8s-learning-pack"
      Cluster = var.cluster_name
    }
  }
}

module "eks_lab" {
  source = "./modules/eks-lab"

  cluster_name       = var.cluster_name
  public_access_cidr = var.public_access_cidr
}

output "kubeconfig_command" {
  description = "Run this command with the same AWS identity you used for Terraform."
  value       = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks_lab.cluster_name} --alias ${module.eks_lab.cluster_name}"
}
