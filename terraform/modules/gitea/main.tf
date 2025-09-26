# Gitea Kubernetes Terraform Module
# This module deploys Gitea Git server on Kubernetes with optional PostgreSQL database
#
# Features:
# - Supports both SQLite (cost-effective) and PostgreSQL (production-ready) backends
# - Configurable resource limits and requests
# - Optional ingress with TLS support
# - Persistent storage for data and repositories
# - Health checks and probes
# - Kubernetes-native configuration

terraform {
  required_version = ">= 1.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
  }
}