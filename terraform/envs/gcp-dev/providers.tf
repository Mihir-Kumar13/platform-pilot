provider "google" {
  project = var.project_id
  region  = var.region

  # Every resource that supports labels gets these automatically.
  default_labels = local.labels
}
