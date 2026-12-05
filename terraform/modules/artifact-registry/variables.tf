variable "project_id" {
  description = "GCP project ID where the repository is created."
  type        = string
}

variable "region" {
  description = "Region of the repository (keep it next to the cluster to avoid egress cost)."
  type        = string
}

variable "repository_id" {
  description = "Name of the Docker repository."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,61}[a-z0-9]$", var.repository_id))
    error_message = "repository_id must be lowercase letters, digits and dashes."
  }
}

variable "description" {
  description = "Human-readable description of the repository."
  type        = string
  default     = "Container images managed by Terraform."
}

variable "labels" {
  description = "Labels for the repository. Must include env and owner; managed_by is added automatically."
  type        = map(string)

  validation {
    condition     = contains(keys(var.labels), "env") && contains(keys(var.labels), "owner")
    error_message = "labels must include \"env\" and \"owner\"."
  }
}

variable "kms_key_name" {
  description = "Optional Cloud KMS key for CMEK encryption. null uses Google-managed keys."
  type        = string
  default     = null
}

variable "keep_recent_versions" {
  description = "Cleanup policy: always keep this many most recent image versions."
  type        = number
  default     = 10

  validation {
    condition     = var.keep_recent_versions >= 1
    error_message = "keep_recent_versions must be at least 1."
  }
}

variable "untagged_max_age_days" {
  description = "Cleanup policy: delete untagged images older than this many days."
  type        = number
  default     = 14

  validation {
    condition     = var.untagged_max_age_days >= 1
    error_message = "untagged_max_age_days must be at least 1."
  }
}

variable "readers" {
  description = "IAM members allowed to pull images (e.g. the GKE node SA). Keyed by a stable name."
  type        = map(string)
  default     = {}
}

variable "writers" {
  description = "IAM members allowed to push images (e.g. the CI SA). Keyed by a stable name."
  type        = map(string)
  default     = {}
}
