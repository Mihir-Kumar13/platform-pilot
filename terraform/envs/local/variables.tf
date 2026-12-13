variable "cluster_name" {
  description = "Name of the kind cluster (Docker containers are named after it)."
  type        = string
  default     = "platform-pilot"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.cluster_name))
    error_message = "cluster_name must be lowercase letters, digits and dashes."
  }
}

variable "node_image" {
  description = "kindest/node image. Keep the Kubernetes version close to the GKE REGULAR channel."
  type        = string
  default     = "kindest/node:v1.36.4"
}

variable "worker_count" {
  description = "Number of worker nodes (besides the control plane)."
  type        = number
  default     = 1

  validation {
    condition     = var.worker_count >= 0 && var.worker_count <= 3
    error_message = "worker_count must be 0-3 (laptop friendly)."
  }
}
