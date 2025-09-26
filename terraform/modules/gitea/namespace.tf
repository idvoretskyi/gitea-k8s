# Kubernetes namespace for Gitea deployment
resource "kubernetes_namespace" "gitea" {
  metadata {
    name        = var.namespace
    labels      = local.common_labels
    annotations = var.annotations
  }
}