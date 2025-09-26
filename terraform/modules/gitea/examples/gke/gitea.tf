# Gitea deployment using the Terraform module
# Cost-optimized configuration for PoC environments

module "gitea" {
  source = "../.."

  # Namespace with environment suffix
  namespace = "gitea-${var.environment}"

  # Gitea application configuration
  gitea_image    = "gitea/gitea:1.21"
  gitea_replicas = 1

  # Database configuration - SQLite for cost savings
  postgres_enabled = false  # Avoids PostgreSQL overhead and costs

  # Demo authentication (clearly marked for PoC use)
  gitea_admin_user     = "admin"
  gitea_admin_password = "poc-password-123"  # DEMO PASSWORD - Change for production!
  gitea_admin_email    = "admin@${local.gitea_hostname}"

  # Storage configuration
  storage_class      = "standard"        # Standard storage class
  gitea_storage_size = "2Gi"            # Minimal storage for PoC

  # Ingress configuration (disabled by default to avoid LoadBalancer costs)
  ingress_enabled = var.enable_ingress
  ingress_host    = local.gitea_hostname
  ingress_class   = "gce"

  # Ultra-minimal resource requirements for maximum cost savings
  gitea_resources = {
    requests = {
      cpu    = "25m"    # Ultra minimal CPU request
      memory = "64Mi"   # Ultra minimal memory request
    }
    limits = {
      cpu    = "100m"   # Conservative CPU limit
      memory = "128Mi"  # Conservative memory limit
    }
  }

  # Labels for resource organization and cost tracking
  labels = local.labels

  # Ensure cluster is ready before deploying Gitea
  depends_on = [
    google_container_node_pool.gitea_nodes
  ]
}