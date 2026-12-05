# Note: service accounts and WIF pools do not support labels in GCP.

locals {
  # Flatten {sa => [roles]} into one map so each binding is its own resource.
  project_role_bindings = merge([
    for sa_id, sa in var.service_accounts : {
      for role in sa.project_roles : "${sa_id}|${role}" => { sa_id = sa_id, role = role }
    }
  ]...)

  # Trust only the given repo AND the given branches/events/environments (OIDC "sub" claim).
  github_attribute_condition = var.github_wif == null ? null : format(
    "assertion.repository == \"%s\" && (%s)",
    var.github_wif.repository,
    join(" || ", [for s in var.github_wif.allowed_subjects : "assertion.sub == \"repo:${var.github_wif.repository}:${s}\""])
  )
}

resource "google_service_account" "this" {
  for_each = var.service_accounts

  project      = var.project_id
  account_id   = each.key
  display_name = each.value.display_name
  description  = each.value.description
}

# Additive member bindings: never take over roles managed elsewhere.
resource "google_project_iam_member" "this" {
  for_each = local.project_role_bindings

  project = var.project_id
  role    = each.value.role
  member  = google_service_account.this[each.value.sa_id].member
}

# Workload Identity: KSA "ns/name" may impersonate this GSA. Scoped to the SA, not the project.
resource "google_service_account_iam_member" "workload_identity" {
  for_each = var.workload_identity_bindings

  service_account_id = google_service_account.this[each.value.service_account].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[${each.value.k8s_namespace}/${each.value.k8s_service_account}]"
}

# ---- GitHub Actions keyless auth (Workload Identity Federation) ----

resource "google_iam_workload_identity_pool" "github" {
  count = var.github_wif == null ? 0 : 1 # optional single object, so count is clearer here

  project                   = var.project_id
  workload_identity_pool_id = var.github_wif.pool_id
  display_name              = "GitHub Actions"
  description               = "Short-lived tokens for GitHub Actions. No service account keys."
}

resource "google_iam_workload_identity_pool_provider" "github" {
  # checkov:skip=CKV_GCP_125:Condition pins repo AND sub claims via local.github_attribute_condition; checkov cannot resolve it when the module is scanned alone (input is null). Wildcards are blocked by variable validation.
  count = var.github_wif == null ? 0 : 1

  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github[0].workload_identity_pool_id
  workload_identity_pool_provider_id = var.github_wif.provider_id
  display_name                       = "GitHub OIDC"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }

  # Without this any GitHub repo (or any branch of ours) could get tokens from the pool.
  attribute_condition = local.github_attribute_condition

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "github_wif" {
  count = var.github_wif == null ? 0 : 1

  service_account_id = google_service_account.this[var.github_wif.service_account].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github[0].name}/attribute.repository/${var.github_wif.repository}"
}
