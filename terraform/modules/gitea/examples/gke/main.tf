terraform {
  required_version = ">= 1.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
    external = {
      source  = "hashicorp/external"
      version = "~> 2.3"
    }
  }
}

# Data sources to read from gcloud CLI configuration
data "google_client_config" "default" {}

data "google_project" "current" {}

# External data sources to read gcloud configuration directly
data "external" "gcloud_config" {
  program = ["sh", "-c", <<-EOT
    REGION=$(gcloud config get compute/region 2>/dev/null || echo "")
    ZONE=$(gcloud config get compute/zone 2>/dev/null || echo "")
    PROJECT=$(gcloud config get project 2>/dev/null || echo "")

    cat <<EOF
{
  "region": "$REGION",
  "zone": "$ZONE",
  "project": "$PROJECT"
}
EOF
  EOT
  ]
}

# Variables with smart defaults - no hardcoded values
variable "project_id" {
  description = "GCP Project ID (auto-detected from gcloud config if not specified)"
  type        = string
  default     = null
}

variable "region" {
  description = "GCP region (auto-detected from gcloud config, fallback to us-central1 for cost)"
  type        = string
  default     = null
}

variable "zone" {
  description = "GCP zone (auto-derived from region for cost optimization)"
  type        = string
  default     = null
}

variable "cluster_name" {
  description = "GKE cluster name (auto-generated based on project)"
  type        = string
  default     = null
}

variable "node_count" {
  description = "Number of nodes (optimized for cost)"
  type        = number
  default     = 1
}

variable "machine_type" {
  description = "Machine type (cost-optimized)"
  type        = string
  default     = "e2-small"
}

variable "gitea_hostname" {
  description = "Hostname for Gitea (auto-generated for local access)"
  type        = string
  default     = null
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "poc"
}

variable "enable_ingress" {
  description = "Enable external ingress (adds cost)"
  type        = bool
  default     = false
}

# Smart local values that auto-detect configuration
locals {
  # Project ID: use provided value or detect from gcloud
  project_id = coalesce(
    var.project_id,
    data.external.gcloud_config.result.project != "" ? data.external.gcloud_config.result.project : data.google_project.current.project_id
  )

  # Region: use provided value or detect from gcloud config (no hardcoded fallbacks)
  region = coalesce(
    var.region,
    data.external.gcloud_config.result.region != "" ? data.external.gcloud_config.result.region : null
  )

  # Zone: use provided value or detect from gcloud config (no hardcoded fallbacks)
  zone = coalesce(
    var.zone,
    data.external.gcloud_config.result.zone != "" ? data.external.gcloud_config.result.zone : null
  )

  # Generate meaningful cluster name
  cluster_name = coalesce(
    var.cluster_name,
    "gitea-poc-${random_string.cluster_suffix.result}"
  )

  # Generate local-friendly hostname (no external DNS costs)
  gitea_hostname = coalesce(
    var.gitea_hostname,
    "gitea.${local.project_id}.local"
  )

  # Cost-optimized labels
  labels = {
    environment     = var.environment
    cost-optimized  = "true"
    deployment-type = "poc"
    managed-by      = "terraform"
    auto-configured = "true"
  }
}

# Generate unique suffix for cluster name
resource "random_string" "cluster_suffix" {
  length  = 4
  lower   = true
  upper   = false
  numeric = true
  special = false
}

# Configure the Google Cloud Provider
# Uses GOOGLE_CLOUD_PROJECT and GOOGLE_REGION env vars or gcloud defaults
provider "google" {
  # Let gcloud CLI handle authentication and project/region detection
}

# Cost-optimized GKE Cluster (Zonal, not Regional)
resource "google_container_cluster" "gitea_cluster" {
  name     = local.cluster_name
  location = local.zone  # Zonal cluster is much cheaper

  remove_default_node_pool = true
  initial_node_count       = 1

  # Minimal configuration for maximum cost savings
  network_policy {
    enabled = false  # Reduces overhead
  }

  # Workload Identity for security (minimal cost impact)
  workload_identity_config {
    workload_pool = "${local.project_id}.svc.id.goog"
  }

  # Minimal logging and monitoring for cost
  logging_config {
    enable_components = ["SYSTEM_COMPONENTS"]
  }

  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS"]
  }

  # Auto-updates for maintenance efficiency
  release_channel {
    channel = "STABLE"
  }

  resource_labels = local.labels
}

# Cost-optimized Node Pool
resource "google_container_node_pool" "gitea_nodes" {
  name       = "${local.cluster_name}-nodes"
  location   = local.zone
  cluster    = google_container_cluster.gitea_cluster.name
  node_count = var.node_count

  node_config {
    preemptible  = true  # 80% cost reduction!
    machine_type = var.machine_type  # e2-micro for minimal cost

    # Minimal disk configuration
    disk_size_gb = 20  # Minimum allowed
    disk_type    = "pd-standard"  # Cheaper than SSD

    # Minimal scopes for cost
    oauth_scopes = [
      "https://www.googleapis.com/auth/devstorage.read_only",
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring",
    ]

    labels = merge(local.labels, {
      preemptible = "true"
    })

    tags = ["gitea-poc", "cost-optimized"]
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  upgrade_settings {
    max_surge       = 1
    max_unavailable = 0
  }
}

# Configure Kubernetes provider
provider "kubernetes" {
  host                   = "https://${google_container_cluster.gitea_cluster.endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(google_container_cluster.gitea_cluster.master_auth.0.cluster_ca_certificate)
}

# Deploy Gitea with cost-optimized settings
module "gitea" {
  source = "../.."

  namespace = "gitea-${var.environment}"

  # Minimal Gitea configuration
  gitea_image    = "gitea/gitea:1.21"
  gitea_replicas = 1

  # SQLite for cost savings (no PostgreSQL overhead)
  postgres_enabled = false

  # Demo credentials for PoC (clearly marked)
  gitea_admin_user     = "admin"
  gitea_admin_password = "poc-password-123"  # DEMO PASSWORD - Change for production!
  gitea_admin_email    = "admin@${local.gitea_hostname}"

  # Minimal storage
  storage_class      = "standard"
  gitea_storage_size = "2Gi"

  # Ingress only if explicitly enabled (adds LoadBalancer costs)
  ingress_enabled = var.enable_ingress
  ingress_host    = local.gitea_hostname
  ingress_class   = "gce"

  # Ultra-minimal resource requirements
  gitea_resources = {
    requests = {
      cpu    = "25m"    # Ultra minimal CPU
      memory = "64Mi"   # Ultra minimal memory
    }
    limits = {
      cpu    = "100m"   # Conservative limit
      memory = "128Mi"  # Conservative limit
    }
  }

  # Cost-tracking labels
  labels = local.labels

  depends_on = [
    google_container_node_pool.gitea_nodes
  ]
}

# Outputs with all detected/generated values
output "configuration_summary" {
  description = "Summary of auto-detected configuration"
  value = {
    project_id     = local.project_id
    region         = local.region
    zone           = local.zone
    cluster_name   = local.cluster_name
    gitea_hostname = local.gitea_hostname
    environment    = var.environment
  }
}

output "cost_optimization" {
  description = "Cost optimization features enabled"
  value = {
    preemptible_nodes    = true
    machine_type         = var.machine_type
    zonal_cluster        = true
    minimal_storage      = "2Gi"
    sqlite_database      = true
    ingress_disabled     = !var.enable_ingress
    estimated_monthly    = "~$5-8 USD"
  }
}

output "access_commands" {
  description = "Commands to access the deployment"
  value = {
    connect_cluster = "gcloud container clusters get-credentials ${local.cluster_name} --zone ${local.zone} --project ${local.project_id}"
    port_forward    = "kubectl port-forward -n gitea-${var.environment} svc/gitea 3000:3000"
    access_url      = "http://localhost:3000"
    demo_login      = "admin / poc-password-123"
  }
}

output "cleanup_commands" {
  description = "Commands for cleanup and cost management"
  value = {
    stop_cluster    = "gcloud container clusters resize ${local.cluster_name} --num-nodes=0 --zone=${local.zone}"
    start_cluster   = "gcloud container clusters resize ${local.cluster_name} --num-nodes=${var.node_count} --zone=${local.zone}"
    destroy_all     = "terraform destroy"
  }
}

output "detected_config" {
  description = "Configuration values that were auto-detected"
  value = {
    gcloud_project = try(data.google_project.current.project_id, "not-detected")
    gcloud_region  = try(data.google_client_config.default.region, "not-detected")
    gcloud_zone    = try(data.google_client_config.default.zone, "not-detected")
    used_project   = local.project_id
    used_region    = local.region
    used_zone      = local.zone
  }
}