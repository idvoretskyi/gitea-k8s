# Gitea Kubernetes Terraform Module
#
# A production-ready, modular Terraform module for deploying Gitea Git server on Kubernetes
# with cost optimization, security best practices, and zero-configuration capabilities.
#
# ## Key Features:
# - **🏗️ Modular Architecture**: Clean separation of concerns across multiple files
# - **💰 Cost Optimized**: Support for preemptible instances and minimal resource usage
# - **🗂️ Flexible Database**: Choice between SQLite (cost-effective) and PostgreSQL (production-ready)
# - **🔒 Security First**: Security contexts, secrets management, and non-root containers
# - **📊 Observability**: Health checks, resource monitoring, and structured logging
# - **🌐 Production Ready**: Ingress support with TLS, persistent storage, and HA capabilities
#
# ## Architecture:
# ```
# ┌─────────────────────────────────────────────────────────────────────┐
# │ Kubernetes Namespace                                                │
# │ ┌─────────────────┐ ┌─────────────────┐ ┌─────────────────────────┐ │
# │ │ ConfigMap       │ │ Secrets         │ │ Persistent Volumes      │ │
# │ │ - app.ini       │ │ - DB passwords  │ │ - Gitea data (repos)    │ │
# │ │ - Server config │ │ - Admin creds   │ │ - PostgreSQL data (opt) │ │
# │ └─────────────────┘ └─────────────────┘ └─────────────────────────┘ │
# │                                                                     │
# │ ┌─────────────────┐ ┌─────────────────┐ ┌─────────────────────────┐ │
# │ │ Gitea Pod       │ │ PostgreSQL Pod  │ │ Ingress (optional)      │ │
# │ │ - HTTP :3000    │ │ - DB :5432      │ │ - TLS termination       │ │
# │ │ - SSH  :22      │ │ - Optional      │ │ - External access       │ │
# │ │ - Health checks │ │ - HA ready      │ │ - Cert management       │ │
# │ └─────────────────┘ └─────────────────┘ └─────────────────────────┘ │
# └─────────────────────────────────────────────────────────────────────┘
# ```
#
# ## File Organization:
# - **main.tf**: This file - module documentation and overview
# - **versions.tf**: Terraform and provider version requirements
# - **variables.tf**: Input variables with comprehensive documentation
# - **outputs.tf**: Output values for integration and access
# - **locals.tf**: Local values and computed configuration
# - **namespace.tf**: Kubernetes namespace resource
# - **storage.tf**: Persistent Volume Claims for data storage
# - **secrets.tf**: Kubernetes secrets for sensitive data
# - **configmap.tf**: ConfigMap for application configuration
# - **gitea.tf**: Gitea application deployment and service
# - **postgres.tf**: Optional PostgreSQL database deployment
# - **ingress.tf**: Optional ingress configuration for external access
# - **manifests/**: Configuration templates and static files
#
# ## Usage Examples:
#
# ### Basic SQLite Deployment (Cost-Effective):
# ```hcl
# module "gitea" {
#   source = "./terraform/modules/gitea"
#
#   namespace        = "gitea-dev"
#   postgres_enabled = false  # Use SQLite
#   ingress_enabled  = false  # Use port-forwarding
# }
# ```
#
# ### Production PostgreSQL Deployment:
# ```hcl
# module "gitea" {
#   source = "./terraform/modules/gitea"
#
#   namespace            = "gitea-prod"
#   postgres_enabled     = true
#   postgres_password    = var.db_password
#   ingress_enabled      = true
#   ingress_host         = "git.company.com"
#   cert_manager_enabled = true
#
#   gitea_resources = {
#     requests = { cpu = "500m", memory = "1Gi" }
#     limits   = { cpu = "1000m", memory = "2Gi" }
#   }
# }
# ```
#
# For complete examples, see the `examples/` directory.