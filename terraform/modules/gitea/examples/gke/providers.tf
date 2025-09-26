# Provider configurations

# Google Cloud Provider
# Uses gcloud CLI for authentication and defaults
provider "google" {
  # Authentication and project configuration handled by gcloud CLI
  # This allows zero-configuration deployments
}

# Kubernetes Provider
# Connects to the GKE cluster using Google Cloud authentication
provider "kubernetes" {
  host                   = "https://${google_container_cluster.gitea_cluster.endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(google_container_cluster.gitea_cluster.master_auth.0.cluster_ca_certificate)
}