variable "region" {
  description = "AWS region assigned for the lab."
  type        = string
  default     = "eu-central-1"
}

variable "aws_account_id" {
  description = "The assigned lab account ID, not your personal or production account."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Use the 12-digit AWS lab account ID."
  }
}

variable "cluster_name" {
  description = "A unique name for your cluster within the lab account."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,39}$", var.cluster_name))
    error_message = "Use 1–40 lowercase letters, digits, or hyphens, starting with a letter."
  }
}

variable "public_access_cidr" {
  description = "Your terminal's public IPv4 address in /32 notation."
  type        = string
}
