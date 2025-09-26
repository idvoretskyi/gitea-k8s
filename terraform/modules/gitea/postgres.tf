# PostgreSQL database deployment and service
# Only deployed when postgres_enabled = true

# PostgreSQL deployment
resource "kubernetes_deployment" "postgres" {
  count = var.postgres_enabled ? 1 : 0

  metadata {
    name      = "postgres"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.postgres_labels
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        "app.kubernetes.io/name"     = "postgres"
        "app.kubernetes.io/instance" = "gitea-postgres"
      }
    }

    template {
      metadata {
        labels = local.postgres_labels
      }

      spec {
        container {
          name  = "postgres"
          image = var.postgres_image

          env_from {
            secret_ref {
              name = kubernetes_secret.postgres_secret[0].metadata[0].name
            }
          }

          port {
            container_port = 5432
            name           = "postgres"
          }

          volume_mount {
            name       = "postgres-storage"
            mount_path = "/var/lib/postgresql/data"
          }

          resources {
            requests = {
              cpu    = var.postgres_resources.requests.cpu
              memory = var.postgres_resources.requests.memory
            }
            limits = {
              cpu    = var.postgres_resources.limits.cpu
              memory = var.postgres_resources.limits.memory
            }
          }

          liveness_probe {
            exec {
              command = ["pg_isready", "-U", var.postgres_user]
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }

          readiness_probe {
            exec {
              command = ["pg_isready", "-U", var.postgres_user]
            }
            initial_delay_seconds = 5
            period_seconds        = 5
          }
        }

        volume {
          name = "postgres-storage"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim.postgres_pvc[0].metadata[0].name
          }
        }
      }
    }
  }

  depends_on = [kubernetes_persistent_volume_claim.postgres_pvc]
}

# PostgreSQL service
resource "kubernetes_service" "postgres" {
  count = var.postgres_enabled ? 1 : 0

  metadata {
    name      = "postgres"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.postgres_labels
  }

  spec {
    selector = {
      "app.kubernetes.io/name"     = "postgres"
      "app.kubernetes.io/instance" = "gitea-postgres"
    }

    port {
      name        = "postgres"
      port        = 5432
      target_port = 5432
      protocol    = "TCP"
    }

    type = "ClusterIP"
  }
}