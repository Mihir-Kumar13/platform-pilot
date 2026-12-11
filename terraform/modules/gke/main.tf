locals {
  labels = merge(var.labels, { managed_by = "terraform" })
}

resource "google_container_cluster" "this" {
  # checkov:skip=CKV_GCP_65:Google Groups for RBAC needs a Google Workspace domain; not available in this project.
  # checkov:skip=CKV_GCP_66:Binary Authorization needs a signing/attestation setup; listed under Next steps.
  # checkov:skip=CKV_GCP_24:PodSecurityPolicy was removed in Kubernetes 1.25; Pod Security Admission is used instead.
  # checkov:skip=CKV_GCP_69:No default pool; GKE_METADATA is set on the only node pool (google_container_node_pool.primary), which passes this check.
  project  = var.project_id
  name     = var.name
  location = var.zone # zonal: one control plane, cheaper than regional

  deletion_protection = var.deletion_protection

  # No default node pool: nodes live only in our own pool below.
  # Needs GKE 1.36.4-gke.1469000+ (REGULAR channel default in Dec 2026).
  initial_node_count = 0

  network    = var.network
  subnetwork = var.subnetwork

  # VPC-native (alias IP) networking using the subnet's secondary ranges.
  ip_allocation_policy {
    cluster_secondary_range_name  = var.pods_range_name
    services_secondary_range_name = var.services_range_name
  }

  # Private nodes: no public IPs on VMs. Public endpoint stays on but only
  # for master_authorized_networks, so you can run kubectl from your laptop.
  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
    master_ipv4_cidr_block  = var.master_ipv4_cidr
  }

  master_authorized_networks_config {
    dynamic "cidr_blocks" {
      for_each = var.master_authorized_networks
      content {
        display_name = cidr_blocks.key
        cidr_block   = cidr_blocks.value
      }
    }
  }

  # Pods get Google identities without key files.
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  # Enforce Kubernetes NetworkPolicy (used by the team-namespace module).
  network_policy {
    enabled  = true
    provider = "CALICO"
  }

  addons_config {
    network_policy_config {
      disabled = false
    }
  }

  release_channel {
    channel = var.release_channel
  }

  maintenance_policy {
    recurring_window {
      start_time = var.maintenance_window.start_time
      end_time   = var.maintenance_window.end_time
      recurrence = var.maintenance_window.recurrence
    }
  }

  enable_shielded_nodes       = true
  enable_legacy_abac          = false
  enable_intranode_visibility = true

  master_auth {
    client_certificate_config {
      issue_client_certificate = false
    }
  }

  logging_config {
    enable_components = ["SYSTEM_COMPONENTS", "WORKLOADS"]
  }

  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS"]
  }

  resource_labels = local.labels
}

resource "google_container_node_pool" "primary" {
  project  = var.project_id
  name     = "${var.name}-pool"
  location = var.zone
  cluster  = google_container_cluster.this.name

  autoscaling {
    min_node_count = var.min_nodes
    max_node_count = var.max_nodes
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  # Add a new node before removing an old one: no capacity drop during upgrades.
  upgrade_settings {
    max_surge       = 1
    max_unavailable = 0
  }

  node_config {
    machine_type    = var.machine_type
    spot            = var.spot
    service_account = var.node_service_account
    # Real permissions come from the SA's IAM roles; the scope just allows them.
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
    image_type   = "COS_CONTAINERD"
    disk_size_gb = var.disk_size_gb
    disk_type    = var.disk_type

    labels          = local.labels
    resource_labels = local.labels

    metadata = {
      disable-legacy-endpoints = "true"
    }

    # Pods see only the GKE metadata server, never the node's own identity.
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
  }
}
