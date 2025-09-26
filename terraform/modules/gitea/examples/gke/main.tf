# GKE Gitea Deployment Example
#
# This example demonstrates how to deploy Gitea on Google Kubernetes Engine (GKE)
# with cost optimization and zero-configuration deployment capabilities.
#
# Features:
# - Auto-detects GCP configuration from gcloud CLI
# - Cost-optimized with preemptible instances and minimal resources
# - SQLite database (no PostgreSQL overhead)
# - Zonal cluster deployment for maximum cost savings
# - Zero-hardcoded values - everything is auto-detected or configurable
#
# Estimated monthly cost: ~$5-8 USD
#
# Usage:
#   terraform init
#   terraform apply
#
# The deployment will:
# 1. Auto-detect your gcloud project, region, and zone
# 2. Create a cost-optimized GKE cluster
# 3. Deploy Gitea with minimal resource requirements
# 4. Provide access commands and cost management options

# This file serves as the entry point and documentation
# The actual resources are defined in separate files for better organization:
#
# - versions.tf: Terraform and provider version requirements
# - variables.tf: Input variables with smart defaults
# - data.tf: Data sources for configuration auto-detection
# - locals.tf: Local values and computed configuration
# - providers.tf: Provider configurations
# - gke.tf: GKE cluster and node pool resources
# - gitea.tf: Gitea application deployment
# - outputs.tf: Output values for accessing and managing the deployment