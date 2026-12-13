output "cluster_name" {
  description = "Name of the kind cluster."
  value       = kind_cluster.this.name
}

output "kubeconfig_path" {
  description = "Kubeconfig file for this cluster."
  value       = kind_cluster.this.kubeconfig_path
}

output "kubectl_hint" {
  description = "Command to use the cluster from your shell."
  value       = "export KUBECONFIG=${kind_cluster.this.kubeconfig_path} && kubectl get nodes"
}

output "endpoint" {
  description = "API server URL (used by the kubernetes/helm providers in Phase 5)."
  value       = kind_cluster.this.endpoint
}
