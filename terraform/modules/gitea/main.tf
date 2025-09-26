terraform {
  required_version = ">= 1.0"
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
  }
}

locals {
  common_labels = merge(
    {
      "app.kubernetes.io/name"       = "gitea"
      "app.kubernetes.io/instance"   = "gitea"
      "app.kubernetes.io/component"  = "git-server"
      "app.kubernetes.io/part-of"    = "gitea"
      "app.kubernetes.io/managed-by" = "terraform"
    },
    var.labels
  )

  postgres_labels = merge(
    {
      "app.kubernetes.io/name"       = "postgres"
      "app.kubernetes.io/instance"   = "gitea-postgres"
      "app.kubernetes.io/component"  = "database"
      "app.kubernetes.io/part-of"    = "gitea"
      "app.kubernetes.io/managed-by" = "terraform"
    },
    var.labels
  )
}

# Namespace
resource "kubernetes_namespace" "gitea" {
  metadata {
    name        = var.namespace
    labels      = local.common_labels
    annotations = var.annotations
  }
}

# ConfigMap for Gitea configuration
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

# Secret for sensitive data
resource "kubernetes_secret" "gitea_secret" {
  metadata {
    name      = "gitea-secret"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.common_labels
  }

  type = "Opaque"

  data = {
    postgres_password    = base64encode(var.postgres_password != null ? var.postgres_password : "not-used")
    gitea_admin_password = base64encode(var.gitea_admin_password)
  }
}

# PostgreSQL Secret
resource "kubernetes_secret" "postgres_secret" {
  count = var.postgres_enabled ? 1 : 0

  metadata {
    name      = "postgres-secret"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.postgres_labels
  }

  type = "Opaque"

  data = {
    POSTGRES_DB       = base64encode(var.postgres_database)
    POSTGRES_USER     = base64encode(var.postgres_user)
    POSTGRES_PASSWORD = base64encode(var.postgres_password)
  }
}

# PostgreSQL PVC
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

# Gitea PVC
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

# PostgreSQL Deployment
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

# PostgreSQL Service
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

# Gitea Deployment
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

          env {
            name = "GITEA__database__PASSWD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.gitea_secret.metadata[0].name
                key  = "postgres_password"
              }
            }
          }

          env {
            name  = "GITEA__database__DB_TYPE"
            value = var.postgres_enabled ? "postgres" : "sqlite3"
          }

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

          env {
            name  = "GITEA__server__ROOT_URL"
            value = var.ingress_enabled ? "https://${var.ingress_host}/" : "http://localhost:3000/"
          }

          env {
            name  = "GITEA__security__INSTALL_LOCK"
            value = "true"
          }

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

        volume {
          name = "gitea-storage"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim.gitea_pvc.metadata[0].name
          }
        }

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

# Gitea Service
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

# Ingress
resource "kubernetes_ingress_v1" "gitea" {
  count = var.ingress_enabled ? 1 : 0

  metadata {
    name      = "gitea"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.common_labels

    annotations = merge(
      {
        "kubernetes.io/ingress.class" = var.ingress_class
        "nginx.ingress.kubernetes.io/proxy-body-size" = "0"
        "nginx.ingress.kubernetes.io/proxy-read-timeout" = "600"
        "nginx.ingress.kubernetes.io/proxy-send-timeout" = "600"
      },
      var.cert_manager_enabled ? {
        "cert-manager.io/cluster-issuer" = var.cert_manager_issuer
      } : {},
      var.annotations
    )
  }

  spec {
    dynamic "tls" {
      for_each = var.cert_manager_enabled ? [1] : []
      content {
        hosts       = [var.ingress_host]
        secret_name = "gitea-tls"
      }
    }

    rule {
      host = var.ingress_host

      http {
        path {
          path      = "/"
          path_type = "Prefix"

          backend {
            service {
              name = kubernetes_service.gitea.metadata[0].name
              port {
                number = 3000
              }
            }
          }
        }
      }
    }
  }
}