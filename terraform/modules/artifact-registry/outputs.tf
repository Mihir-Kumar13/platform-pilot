output "repository_id" {
  description = "ID of the repository."
  value       = google_artifact_registry_repository.this.id
}

output "repository_url" {
  description = "Docker host/path to tag and push images to (REGION-docker.pkg.dev/PROJECT/REPO)."
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.this.repository_id}"
}
