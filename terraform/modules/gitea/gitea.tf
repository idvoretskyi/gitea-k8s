# Gitea application deployment and service

# Gitea deployment
resource "kubernetes_deployment" "gitea" {
  metadata {
    name      = "gitea"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    replicas = var.gitea_replicas

    selector {
      match_labels = {
        "app.kubernetes.io/name"     = "gitea"
        "app.kubernetes.io/instance" = "gitea"
      }
    }

    template {
      metadata {
        labels = local.common_labels
      }

      spec {
        container {
          name  = "gitea"
          image = var.gitea_image

          port {
            container_port = 3000
            name           = "http"
          }

          port {
            container_port = 22
            name           = "ssh"
          }

          # Database password (works for both PostgreSQL and SQLite modes)
          env {
            name = "GITEA__database__PASSWD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.gitea_secret.metadata[0].name
                key  = "postgres_password"
              }
            }
          }

          # Database type configuration
          env {
            name  = "GITEA__database__DB_TYPE"
            value = var.postgres_enabled ? "postgres" : "sqlite3"
          }

          # PostgreSQL-specific environment variables (only set when PostgreSQL is enabled)
          dynamic "env" {
            for_each = var.postgres_enabled ? [1] : []
            content {
              name  = "GITEA__database__HOST"
              value = "${kubernetes_service.postgres[0].metadata[0].name}:5432"
            }
          }

          dynamic "env" {
            for_each = var.postgres_enabled ? [1] : []
            content {
              name  = "GITEA__database__NAME"
              value = var.postgres_database
            }
          }

          dynamic "env" {
            for_each = var.postgres_enabled ? [1] : []
            content {
              name  = "GITEA__database__USER"
              value = var.postgres_user
            }
          }

          # Server configuration
          env {
            name  = "GITEA__server__ROOT_URL"
            value = var.ingress_enabled ? "https://${var.ingress_host}/" : "http://localhost:3000/"
          }

          env {
            name  = "GITEA__security__INSTALL_LOCK"
            value = "true"
          }

          # Volume mounts
          volume_mount {
            name       = "gitea-storage"
            mount_path = "/data"
          }

          volume_mount {
            name       = "gitea-config"
            mount_path = "/data/gitea/conf/app.ini"
            sub_path   = "app.ini"
            read_only  = true
          }

          # Resource limits and requests
          resources {
            requests = {
              cpu    = var.gitea_resources.requests.cpu
              memory = var.gitea_resources.requests.memory
            }
            limits = {
              cpu    = var.gitea_resources.limits.cpu
              memory = var.gitea_resources.limits.memory
            }
          }

          # Health checks
          liveness_probe {
            http_get {
              path = "/api/healthz"
              port = 3000
            }
            initial_delay_seconds = 200
            period_seconds        = 10
          }

          readiness_probe {
            http_get {
              path = "/api/healthz"
              port = 3000
            }
            initial_delay_seconds = 5
            period_seconds        = 10
          }
        }

        # Persistent storage volume
        volume {
          name = "gitea-storage"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim.gitea_pvc.metadata[0].name
          }
        }

        # Configuration volume
        volume {
          name = "gitea-config"
          config_map {
            name = kubernetes_config_map.gitea_config.metadata[0].name
          }
        }
      }
    }
  }

  depends_on = [
    kubernetes_persistent_volume_claim.gitea_pvc,
    kubernetes_deployment.postgres
  ]
}

# Gitea service
resource "kubernetes_service" "gitea" {
  metadata {
    name      = "gitea"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    selector = {
      "app.kubernetes.io/name"     = "gitea"
      "app.kubernetes.io/instance" = "gitea"
    }

    port {
      name        = "http"
      port        = 3000
      target_port = 3000
      protocol    = "TCP"
    }

    port {
      name        = "ssh"
      port        = 22
      target_port = 22
      protocol    = "TCP"
    }

    type = "ClusterIP"
  }
}