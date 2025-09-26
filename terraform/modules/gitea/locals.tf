# Local values for consistent labeling and configuration
locals {
  # Common labels applied to all Gitea resources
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

  # Labels specific to PostgreSQL resources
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