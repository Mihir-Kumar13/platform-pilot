variable "project_id" {
  description = "GCP project ID where service accounts and bindings are created."
  type        = string
}

variable "service_accounts" {
  description = <<-EOT
    Service accounts to create, keyed by account_id (6-30 chars).
    project_roles are granted at project level; keep them least-privilege.
  EOT
  type = map(object({
    display_name  = string
    description   = optional(string, "")
    project_roles = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for id in keys(var.service_accounts) : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", id))])
    error_message = "Each service account key must be a valid account_id (6-30 chars, lowercase, digits, dashes)."
  }

  # Broad or impersonation roles at project level break least privilege.
  validation {
    condition = alltrue(flatten([
      for sa in values(var.service_accounts) : [
        for r in sa.project_roles : !contains([
          "roles/owner",
          "roles/editor",
          "roles/iam.serviceAccountUser",
          "roles/iam.serviceAccountTokenCreator",
          "roles/iam.securityAdmin",
        ], r)
      ]
    ]))
    error_message = "project_roles must not include owner, editor, securityAdmin or service account impersonation roles."
  }
}

variable "workload_identity_bindings" {
  description = <<-EOT
    GKE Workload Identity: lets a Kubernetes ServiceAccount act as a Google
    service account (no key files). Keyed by a free-form name.
    Apply only after a cluster with Workload Identity exists in the project.
  EOT
  type = map(object({
    service_account     = string # key in var.service_accounts
    k8s_namespace       = string
    k8s_service_account = string
  }))
  default = {}
}

variable "github_wif" {
  description = <<-EOT
    Workload Identity Federation for GitHub Actions (keyless CI).
    Set to null to skip. Only workflows from `repository` can use it.
  EOT
  type = object({
    pool_id         = optional(string, "github")
    provider_id     = optional(string, "github-oidc")
    repository      = string # "owner/repo"
    service_account = string # key in var.service_accounts
    # GitHub OIDC "sub" values allowed to get tokens, without the "repo:owner/repo:" prefix.
    # e.g. "ref:refs/heads/main", "pull_request", "environment:production"
    allowed_subjects = optional(list(string), ["ref:refs/heads/main", "pull_request"])
  })
  default = null

  validation {
    condition     = var.github_wif == null || can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_wif.repository))
    error_message = "github_wif.repository must look like \"owner/repo\"."
  }

  validation {
    condition     = var.github_wif == null || (length(var.github_wif.allowed_subjects) > 0 && alltrue([for s in var.github_wif.allowed_subjects : !strcontains(s, "*")]))
    error_message = "github_wif.allowed_subjects must be non-empty and must not contain wildcards."
  }
}
