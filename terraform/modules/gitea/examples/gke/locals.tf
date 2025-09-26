# Local values for smart configuration detection and resource naming

locals {
  # Project ID: use provided value or auto-detect from gcloud
  project_id = coalesce(
    var.project_id,
    data.external.gcloud_config.result.project != "" ? data.external.gcloud_config.result.project : data.google_project.current.project_id
  )

  # Region: use provided value or auto-detect from gcloud config
  region = coalesce(
    var.region,
    data.external.gcloud_config.result.region != "" ? data.external.gcloud_config.result.region : null
  )

  # Zone: use provided value or auto-detect from gcloud config
  zone = coalesce(
    var.zone,
    data.external.gcloud_config.result.zone != "" ? data.external.gcloud_config.result.zone : null
  )

  # Generate meaningful cluster name with unique suffix
  cluster_name = coalesce(
    var.cluster_name,
    "gitea-poc-${random_string.cluster_suffix.result}"
  )

  # Generate hostname for local access (avoids DNS costs)
  gitea_hostname = coalesce(
    var.gitea_hostname,
    "gitea.${local.project_id}.local"
  )

  # Common labels for resource organization and cost tracking
  labels = {
    environment     = var.environment
    cost-optimized  = "true"
    deployment-type = "poc"
    managed-by      = "terraform"
    auto-configured = "true"
  }
}