# Google Kubernetes Engine (GKE) cluster and node pool
# Cost-optimized configuration for PoC deployments

# Random suffix for unique cluster naming
resource "random_string" "cluster_suffix" {
  length  = 4
  lower   = true
  upper   = false
  numeric = true
  special = false
}

# GKE Cluster - Zonal deployment for cost optimization
resource "google_container_cluster" "gitea_cluster" {
  name     = local.cluster_name
  location = local.zone  # Zonal cluster is significantly cheaper than regional

  # Start with default node pool, then remove it for custom configuration
  remove_default_node_pool = true
  initial_node_count       = 1

  # Minimal network policy configuration to reduce overhead
  network_policy {
    enabled = false
  }

  # Workload Identity for secure pod-to-GCP service communication
  workload_identity_config {
    workload_pool = "${local.project_id}.svc.id.goog"
  }

  # Minimal logging configuration to control costs
  logging_config {
    enable_components = ["SYSTEM_COMPONENTS"]
  }

  # Minimal monitoring configuration to control costs
  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS"]
  }

  # Auto-upgrade settings for maintenance efficiency
  release_channel {
    channel = "STABLE"
  }

  # Resource labels for organization and cost tracking
  resource_labels = local.labels
}

# GKE Node Pool - Cost-optimized with preemptible instances
resource "google_container_node_pool" "gitea_nodes" {
  name       = "${local.cluster_name}-nodes"
  location   = local.zone
  cluster    = google_container_cluster.gitea_cluster.name
  node_count = var.node_count

  node_config {
    # Preemptible instances provide 80% cost savings
    preemptible  = true
    machine_type = var.machine_type

    # Minimal disk configuration
    disk_size_gb = 20                # Minimum allowed size
    disk_type    = "pd-standard"     # Standard disks are cheaper than SSD

    # Minimal OAuth scopes for security and cost
    oauth_scopes = [
      "https://www.googleapis.com/auth/devstorage.read_only",
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring",
    ]

    # Labels for resource organization
    labels = merge(local.labels, {
      preemptible = "true"
    })

    # Network tags for firewall rules if needed
    tags = ["gitea-poc", "cost-optimized"]
  }

  # Automatic node management
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  # Rolling update configuration
  upgrade_settings {
    max_surge       = 1
    max_unavailable = 0
  }
}