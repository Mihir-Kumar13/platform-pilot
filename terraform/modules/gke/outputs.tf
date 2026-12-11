output "cluster_name" {
  description = "Name of the GKE cluster."
  value       = google_container_cluster.this.name
}

output "location" {
  description = "Zone of the cluster."
  value       = google_container_cluster.this.location
}

output "endpoint" {
  description = "Public endpoint of the control plane (reachable only from authorized networks)."
  value       = google_container_cluster.this.endpoint
  sensitive   = true
}

output "workload_identity_pool" {
  description = "Workload Identity pool (PROJECT.svc.id.goog). Use it to build KSA -> GSA bindings."
  value       = google_container_cluster.this.workload_identity_config[0].workload_pool
}

output "node_pool_name" {
  description = "Name of the primary node pool."
  value       = google_container_node_pool.primary.name
}
