variable "project_id" {
  description = "GCP project ID to deploy into."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a valid GCP project ID."
  }
}

variable "region" {
  description = "GCP region, e.g. us-central1."
  type        = string
}

variable "zone" {
  description = "Zone for the zonal cluster; must be inside region, e.g. us-central1-a."
  type        = string
}

variable "env" {
  description = "Environment name, used in names and labels."
  type        = string
  default     = "dev"
}

variable "owner" {
  description = "Owner label (team or person, lowercase)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9_-]{1,63}$", var.owner))
    error_message = "owner must be lowercase letters, digits, _ or - (GCP label rules)."
  }
}

variable "name" {
  description = "Base name for all resources."
  type        = string
  default     = "pilot"
}

variable "subnet_cidr" {
  description = "Node subnet CIDR."
  type        = string
  default     = "10.10.0.0/20"
}

variable "pods_cidr" {
  description = "Pods secondary range CIDR."
  type        = string
  default     = "10.20.0.0/18"
}

variable "services_cidr" {
  description = "Services secondary range CIDR."
  type        = string
  default     = "10.30.0.0/22"
}

variable "master_ipv4_cidr" {
  description = "Private control plane /28 CIDR."
  type        = string
  default     = "172.16.0.0/28"
}

variable "master_authorized_networks" {
  description = "Who may reach the Kubernetes API, e.g. { laptop = \"1.2.3.4/32\" }. Get your IP: curl -s ifconfig.me"
  type        = map(string)
}

variable "spot_nodes" {
  description = "Use Spot VMs for nodes (cheap, can be reclaimed)."
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Block destroy of the cluster. false makes short test runs easy to tear down."
  type        = bool
  default     = false
}

variable "llm_provider" {
  description = "Which LLM API the app and plan reviewer call: openai or anthropic. The key goes into Secret Manager, never into Terraform."
  type        = string
  default     = "openai"

  validation {
    condition     = contains(["openai", "anthropic"], var.llm_provider)
    error_message = "llm_provider must be openai or anthropic."
  }
}

variable "app_namespace" {
  description = "Kubernetes namespace of the runbook assistant."
  type        = string
  default     = "platform"
}

variable "app_k8s_service_account" {
  description = "Kubernetes ServiceAccount of the runbook assistant (set in the Helm chart)."
  type        = string
  default     = "runbook-assistant"
}

variable "github_repository" {
  description = "\"owner/repo\" allowed to deploy via Workload Identity Federation. null skips CI setup."
  type        = string
  default     = null
}
