variable "project_id" {
  description = "GCP project ID where the network is created."
  type        = string
}

variable "region" {
  description = "Region for the subnet, router and NAT (e.g. europe-west1)."
  type        = string
}

variable "name" {
  description = "Base name for network resources (VPC, subnet, router, NAT)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,40}[a-z0-9]$", var.name))
    error_message = "name must be lowercase letters, digits and dashes (3-42 chars)."
  }
}

variable "subnet_cidr" {
  description = "Primary CIDR of the subnet (used by GKE nodes)."
  type        = string

  validation {
    condition     = can(cidrhost(var.subnet_cidr, 0))
    error_message = "subnet_cidr must be a valid CIDR block."
  }
}

variable "pods_cidr" {
  description = "Secondary range CIDR for GKE Pods."
  type        = string

  validation {
    condition     = can(cidrhost(var.pods_cidr, 0))
    error_message = "pods_cidr must be a valid CIDR block."
  }
}

variable "services_cidr" {
  description = "Secondary range CIDR for GKE Services."
  type        = string

  validation {
    condition     = can(cidrhost(var.services_cidr, 0))
    error_message = "services_cidr must be a valid CIDR block."
  }
}

variable "master_ipv4_cidr" {
  description = "The /28 CIDR the private GKE control plane uses. Allowed to reach nodes for webhooks."
  type        = string

  validation {
    condition     = can(cidrhost(var.master_ipv4_cidr, 0)) && endswith(var.master_ipv4_cidr, "/28")
    error_message = "master_ipv4_cidr must be a valid /28 CIDR block."
  }
}

variable "enable_iap_ssh" {
  description = "Allow SSH to nodes only from Google IAP ranges (no public SSH)."
  type        = bool
  default     = true
}

variable "flow_log_sampling" {
  description = "Fraction of VPC flow logs to keep (0.0-1.0). Lower is cheaper."
  type        = number
  default     = 0.5

  validation {
    condition     = var.flow_log_sampling > 0 && var.flow_log_sampling <= 1
    error_message = "flow_log_sampling must be > 0 and <= 1."
  }
}
