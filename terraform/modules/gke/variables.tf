variable "project_id" {
  description = "GCP project ID where the cluster is created."
  type        = string
}

variable "name" {
  description = "Cluster name."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,38}[a-z0-9]$", var.name))
    error_message = "name must be lowercase letters, digits and dashes (3-40 chars)."
  }
}

variable "zone" {
  description = "Zone for a zonal cluster (cheaper than regional), e.g. us-central1-a."
  type        = string

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]-[a-z]$", var.zone))
    error_message = "zone must look like us-central1-a."
  }
}

variable "network" {
  description = "VPC self link or ID (from the network module)."
  type        = string
}

variable "subnetwork" {
  description = "Subnet self link or ID (from the network module)."
  type        = string
}

variable "pods_range_name" {
  description = "Secondary range name for Pods."
  type        = string
}

variable "services_range_name" {
  description = "Secondary range name for Services."
  type        = string
}

variable "master_ipv4_cidr" {
  description = "The /28 CIDR for the private control plane. Must match the network module."
  type        = string
}

variable "master_authorized_networks" {
  description = "CIDRs allowed to reach the Kubernetes API (e.g. your IP as x.x.x.x/32). Keyed by a label."
  type        = map(string)

  validation {
    condition     = length(var.master_authorized_networks) > 0 && alltrue([for c in values(var.master_authorized_networks) : can(cidrhost(c, 0)) && c != "0.0.0.0/0"])
    error_message = "master_authorized_networks needs at least one valid CIDR and must not include 0.0.0.0/0."
  }
}

variable "release_channel" {
  description = "GKE release channel. Google upgrades the cluster inside the maintenance window."
  type        = string
  default     = "REGULAR"

  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE"], var.release_channel)
    error_message = "release_channel must be RAPID, REGULAR or STABLE."
  }
}

variable "maintenance_window" {
  description = "Recurring maintenance window (UTC). GKE needs at least 48h available per 32 days."
  type = object({
    start_time = string
    end_time   = string
    recurrence = string
  })
  default = {
    start_time = "2026-01-03T02:00:00Z"
    end_time   = "2026-01-03T10:00:00Z"
    recurrence = "FREQ=WEEKLY;BYDAY=SA,SU"
  }
}

variable "node_service_account" {
  description = "Email of the dedicated, least-privilege node service account (not the default compute SA)."
  type        = string

  validation {
    condition     = !endswith(var.node_service_account, "-compute@developer.gserviceaccount.com")
    error_message = "Do not use the default compute service account for nodes."
  }
}

variable "machine_type" {
  description = "Machine type for the node pool."
  type        = string
  default     = "e2-medium"
}

variable "spot" {
  description = "Use Spot VMs (much cheaper, can be reclaimed by Google). Good for dev and tests."
  type        = bool
  default     = true
}

variable "min_nodes" {
  description = "Minimum nodes in the pool (autoscaler)."
  type        = number
  default     = 1
}

variable "max_nodes" {
  description = "Maximum nodes in the pool (autoscaler). Caps cost."
  type        = number
  default     = 2

  validation {
    condition     = var.max_nodes >= 1 && var.max_nodes <= 10
    error_message = "max_nodes must be between 1 and 10."
  }
}

variable "disk_size_gb" {
  description = "Boot disk size per node in GB."
  type        = number
  default     = 30
}

variable "disk_type" {
  description = "Boot disk type. pd-standard is cheapest."
  type        = string
  default     = "pd-standard"
}

variable "labels" {
  description = "Labels for the cluster and nodes. Must include env and owner; managed_by is added."
  type        = map(string)

  validation {
    condition     = contains(keys(var.labels), "env") && contains(keys(var.labels), "owner")
    error_message = "labels must include \"env\" and \"owner\"."
  }
}

variable "deletion_protection" {
  description = "Block terraform destroy of the cluster. Keep true for real envs; false for short tests."
  type        = bool
  default     = true
}
