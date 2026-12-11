output "cluster_name" {
  description = "GKE cluster name."
  value       = module.gke.cluster_name
}

output "get_credentials_command" {
  description = "Run this to point kubectl at the cluster."
  value       = "gcloud container clusters get-credentials ${module.gke.cluster_name} --zone ${module.gke.location} --project ${var.project_id}"
}

output "registry_url" {
  description = "Push app images here."
  value       = module.registry.repository_url
}

output "llm_provider" {
  description = "LLM provider the app should use (pass to Helm values)."
  value       = var.llm_provider
}

output "llm_secret_id" {
  description = "Secret Manager secret holding the LLM API key."
  value       = google_secret_manager_secret.llm_api_key.secret_id
}

output "app_gsa_email" {
  description = "Google SA for the app; put it in the Helm ServiceAccount annotation iam.gke.io/gcp-service-account."
  value       = module.iam.service_account_emails["${var.name}-${var.env}-app"]
}

output "github_wif_provider" {
  description = "WIF provider for GitHub Actions (null when CI is not set up)."
  value       = module.iam.github_wif_provider
}
