output "service_account_emails" {
  description = "Map of service account key => email."
  value       = { for k, sa in google_service_account.this : k => sa.email }
}

output "service_account_members" {
  description = "Map of service account key => IAM member string (serviceAccount:...)."
  value       = { for k, sa in google_service_account.this : k => sa.member }
}

output "github_wif_provider" {
  description = "Full WIF provider name for google-github-actions/auth (null if disabled)."
  value       = var.github_wif == null ? null : google_iam_workload_identity_pool_provider.github[0].name
}
