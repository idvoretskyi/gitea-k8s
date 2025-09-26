# Input variables for the GKE deployment
# All variables have smart defaults and auto-detection capabilities

variable "project_id" {
  description = "GCP Project ID (auto-detected from gcloud config if not specified)"
  type        = string
  default     = null
}

variable "region" {
  description = "GCP region (auto-detected from gcloud config if not specified)"
  type        = string
  default     = null
}

variable "zone" {
  description = "GCP zone (auto-detected from gcloud config if not specified)"
  type        = string
  default     = null
}

variable "cluster_name" {
  description = "GKE cluster name (auto-generated with unique suffix if not specified)"
  type        = string
  default     = null
}

variable "node_count" {
  description = "Number of nodes in the cluster (cost-optimized default)"
  type        = number
  default     = 1
}

variable "machine_type" {
  description = "Machine type for cluster nodes (cost-optimized default)"
  type        = string
  default     = "e2-small"
}

variable "gitea_hostname" {
  description = "Hostname for Gitea service (auto-generated for local access if not specified)"
  type        = string
  default     = null
}

variable "environment" {
  description = "Environment name for resource labeling"
  type        = string
  default     = "poc"
}

variable "enable_ingress" {
  description = "Enable external ingress (disabled by default to reduce costs)"
  type        = bool
  default     = false
}