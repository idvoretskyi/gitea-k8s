# ConfigMap for Gitea application configuration

resource "kubernetes_config_map" "gitea_config" {
  metadata {
    name      = "gitea-config"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.common_labels
  }

  data = {
    "app.ini" = templatefile("${path.module}/manifests/gitea-config.ini", {
      postgres_enabled  = var.postgres_enabled
      postgres_host     = var.postgres_enabled ? "postgres" : ""
      postgres_database = var.postgres_database
      postgres_user     = var.postgres_user
      postgres_password = var.postgres_password
    })
  }
}