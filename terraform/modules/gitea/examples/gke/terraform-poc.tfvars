# Cost-Optimized GCP Configuration for PoC
project_id = "your-gcp-project-id"

# Use cheaper regions (us-central1, us-east1, us-west1)
region = "us-central1"
zone   = "us-central1-a"  # Zonal cluster is cheaper than regional

# Minimal cluster configuration
cluster_name = "gitea-poc"
node_count   = 1                    # Single node for PoC
machine_type = "e2-micro"          # Cheapest option: 2 vCPU, 1GB RAM

# Use free DNS service or localhost
gitea_hostname = "gitea.poc.local"  # Will use port-forwarding

# Disable Autopilot for more control over costs
enable_autopilot = false