# Ingress configuration for external access
# Only created when ingress_enabled = true

resource "kubernetes_ingress_v1" "gitea" {
  count = var.ingress_enabled ? 1 : 0

  metadata {
    name      = "gitea"
    namespace = kubernetes_namespace.gitea.metadata[0].name
    labels    = local.common_labels

    annotations = merge(
      {
        "kubernetes.io/ingress.class"               = var.ingress_class
        "nginx.ingress.kubernetes.io/proxy-body-size"    = "0"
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
    # TLS configuration (when cert-manager is enabled)
    dynamic "tls" {
      for_each = var.cert_manager_enabled ? [1] : []
      content {
        hosts       = [var.ingress_host]
        secret_name = "gitea-tls"
      }
    }

    # HTTP routing rules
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