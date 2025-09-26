# Persistent Volume Claims for data storage

# Gitea data storage
resource "kubernetes_persistent_volume_claim" "gitea_pvc" {
  metadata {
    name      = "gitea-pvc"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = var.storage_class

    resources {
      requests = {
        storage = var.gitea_storage_size
      }
    }
  }
}

# PostgreSQL data storage (only created when PostgreSQL is enabled)
resource "kubernetes_persistent_volume_claim" "postgres_pvc" {
  count = var.postgres_enabled ? 1 : 0

  metadata {
    name      = "postgres-pvc"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.postgres_labels
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = var.storage_class

    resources {
      requests = {
        storage = var.postgres_storage_size
      }
    }
  }
}