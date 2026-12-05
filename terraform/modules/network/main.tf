# Note: VPC, subnet, router, NAT and firewall resources do not support
# labels in GCP, so env/owner labels are applied on resources that do.

locals {
  # Google IAP TCP forwarding range: lets admins SSH without public IPs.
  iap_range = "35.235.240.0/20"

  firewall_rules = merge(
    {
      # Nodes, Pods and Services talk to each other freely inside the VPC.
      allow-internal = {
        description   = "Allow internal traffic between nodes, pods and services."
        source_ranges = [var.subnet_cidr, var.pods_cidr, var.services_cidr]
        protocol      = "all"
        ports         = []
      }
      # Private control plane must reach kubelet and admission webhooks on nodes.
      allow-gke-master = {
        description   = "Allow GKE control plane to reach nodes (kubelet, webhooks)."
        source_ranges = [var.master_ipv4_cidr]
        protocol      = "tcp"
        ports         = ["443", "8443", "9443", "10250"]
      }
    },
    var.enable_iap_ssh ? {
      allow-iap-ssh = {
        description   = "Allow SSH only through Identity-Aware Proxy."
        source_ranges = [local.iap_range]
        protocol      = "tcp"
        ports         = ["22"]
      }
    } : {}
  )
}

resource "google_compute_network" "this" {
  project                 = var.project_id
  name                    = "${var.name}-vpc"
  auto_create_subnetworks = false # custom mode: we control every range
  routing_mode            = "REGIONAL"
}

resource "google_compute_subnetwork" "this" {
  project       = var.project_id
  name          = "${var.name}-subnet"
  region        = var.region
  network       = google_compute_network.this.id
  ip_cidr_range = var.subnet_cidr

  # Private nodes have no public IP, so they need this to reach Google APIs.
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "${var.name}-pods"
    ip_cidr_range = var.pods_cidr
  }

  secondary_ip_range {
    range_name    = "${var.name}-services"
    ip_cidr_range = var.services_cidr
  }

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = var.flow_log_sampling
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

# Cloud NAT gives private nodes outbound internet (image pulls, updates)
# without giving them public IPs.
resource "google_compute_router" "this" {
  project = var.project_id
  name    = "${var.name}-router"
  region  = var.region
  network = google_compute_network.this.id
}

resource "google_compute_router_nat" "this" {
  project                            = var.project_id
  name                               = "${var.name}-nat"
  region                             = var.region
  router                             = google_compute_router.this.name
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

resource "google_compute_firewall" "ingress" {
  for_each = local.firewall_rules

  project       = var.project_id
  name          = "${var.name}-${each.key}"
  description   = each.value.description
  network       = google_compute_network.this.id
  direction     = "INGRESS"
  source_ranges = each.value.source_ranges

  allow {
    protocol = each.value.protocol
    ports    = each.value.ports
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }

  lifecycle {
    # Guard rail: no rule in this module may be open to the whole internet.
    precondition {
      condition     = !contains(each.value.source_ranges, "0.0.0.0/0")
      error_message = "Firewall rule ${each.key} must not allow 0.0.0.0/0."
    }
  }
}
