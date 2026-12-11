# GCP dev env: real GKE. Apply only after reading the plan and confirming.
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12"
    }
  }

  # Remote state in a versioned GCS bucket. Bucket name comes from backend.hcl
  # (see backend.hcl.example) so no project name is hardcoded here.
  backend "gcs" {}
}
