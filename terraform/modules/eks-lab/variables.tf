terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

variable "cluster_name" {
  type = string
}

variable "public_access_cidr" {
  type = string

  validation {
    condition     = can(cidrnetmask(var.public_access_cidr)) && endswith(var.public_access_cidr, "/32")
    error_message = "Use one public IPv4 address with /32, for example 203.0.113.10/32."
  }
}

output "cluster_name" {
  value = aws_eks_cluster.lab.name
}
