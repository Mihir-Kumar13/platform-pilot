locals {
  # Kept next to this env (gitignored), so we never touch ~/.kube/config.
  kubeconfig_path = abspath("${path.module}/kubeconfig")
}

resource "kind_cluster" "this" {
  name            = var.cluster_name
  node_image      = var.node_image
  kubeconfig_path = local.kubeconfig_path
  wait_for_ready  = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"
    }

    # Separate workers, so app pods do not run next to the control plane (like GKE).
    dynamic "node" {
      for_each = range(var.worker_count)
      content {
        role = "worker"
      }
    }
  }
}
