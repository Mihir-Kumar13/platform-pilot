locals {
  labels = {
    env        = var.env
    owner      = var.owner
    managed_by = "terraform"
  }

  apis = toset([
    "compute.googleapis.com",
    "container.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
    "artifactregistry.googleapis.com",
    "secretmanager.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ])

  # Node SA: only what nodes need to send logs/metrics. Image pull is granted on the repo.
  node_sa_roles = [
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/stackdriver.resourceMetadata.writer",
    "roles/autoscaling.metricsWriter",
  ]

  ci_enabled = var.github_repository != null
}

resource "google_project_service" "this" {
  for_each = local.apis

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false # turning APIs off on destroy breaks re-applies
}

module "network" {
  source = "../../modules/network"

  project_id       = var.project_id
  region           = var.region
  name             = "${var.name}-${var.env}"
  subnet_cidr      = var.subnet_cidr
  pods_cidr        = var.pods_cidr
  services_cidr    = var.services_cidr
  master_ipv4_cidr = var.master_ipv4_cidr

  depends_on = [google_project_service.this]
}

module "iam" {
  source = "../../modules/iam"

  project_id = var.project_id

  service_accounts = merge(
    {
      "${var.name}-${var.env}-nodes" = {
        display_name  = "GKE nodes (${var.env})"
        description   = "Dedicated least-privilege node SA. Not the default compute SA."
        project_roles = local.node_sa_roles
      }
      "${var.name}-${var.env}-app" = {
        display_name = "Runbook assistant (${var.env})"
        description  = "Used by the app pod via Workload Identity. Reads one secret only."
      }
    },
    local.ci_enabled ? {
      "${var.name}-${var.env}-ci" = {
        display_name = "GitHub Actions (${var.env})"
        description  = "Used by CI via Workload Identity Federation. Pushes images."
      }
    } : {}
  )

  github_wif = local.ci_enabled ? {
    repository      = var.github_repository
    service_account = "${var.name}-${var.env}-ci"
  } : null

  depends_on = [google_project_service.this]
}

module "registry" {
  source = "../../modules/artifact-registry"

  project_id    = var.project_id
  region        = var.region
  repository_id = "${var.name}-${var.env}"
  labels        = local.labels

  readers = { nodes = module.iam.service_account_members["${var.name}-${var.env}-nodes"] }
  writers = local.ci_enabled ? { ci = module.iam.service_account_members["${var.name}-${var.env}-ci"] } : {}

  depends_on = [google_project_service.this]
}

module "gke" {
  source = "../../modules/gke"

  project_id                 = var.project_id
  name                       = "${var.name}-${var.env}"
  zone                       = var.zone
  network                    = module.network.network_id
  subnetwork                 = module.network.subnet_id
  pods_range_name            = module.network.pods_range_name
  services_range_name        = module.network.services_range_name
  master_ipv4_cidr           = var.master_ipv4_cidr
  master_authorized_networks = var.master_authorized_networks
  node_service_account       = module.iam.service_account_emails["${var.name}-${var.env}-nodes"]
  spot                       = var.spot_nodes
  deletion_protection        = var.deletion_protection
  labels                     = local.labels

  # Node SA must have its roles before nodes start, or logging/metrics fail.
  depends_on = [module.iam]
}

# ---- LLM API key (OpenAI or Anthropic) ----
# Terraform creates only the empty secret. You add the value with gcloud,
# so the key never lands in Terraform state or git.
resource "google_secret_manager_secret" "llm_api_key" {
  project   = var.project_id
  secret_id = "llm-api-key"

  labels = merge(local.labels, { llm_provider = var.llm_provider })

  replication {
    auto {}
  }

  depends_on = [google_project_service.this]
}

# The app's Google SA may read this one secret, nothing else.
resource "google_secret_manager_secret_iam_member" "app_reads_key" {
  project   = var.project_id
  secret_id = google_secret_manager_secret.llm_api_key.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = module.iam.service_account_members["${var.name}-${var.env}-app"]
}

# Workload Identity: KSA platform/runbook-assistant acts as the app GSA.
# Built here (not in the iam module) because the identity pool exists only after the cluster.
resource "google_service_account_iam_member" "app_workload_identity" {
  service_account_id = "projects/${var.project_id}/serviceAccounts/${module.iam.service_account_emails["${var.name}-${var.env}-app"]}"
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${module.gke.workload_identity_pool}[${var.app_namespace}/${var.app_k8s_service_account}]"
}
