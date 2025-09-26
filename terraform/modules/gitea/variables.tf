variable "namespace" {
  description = "Kubernetes namespace for Gitea deployment"
  type        = string
  default     = "gitea"
}

variable "gitea_image" {
  description = "Gitea Docker image"
  type        = string
  default     = "gitea/gitea:1.21"
}

variable "gitea_replicas" {
  description = "Number of Gitea replicas"
  type        = number
  default     = 1
}

variable "postgres_enabled" {
  description = "Enable PostgreSQL database (use false for PoC with SQLite)"
  type        = bool
  default     = false  # SQLite for cost-effective PoC
}

variable "postgres_image" {
  description = "PostgreSQL Docker image"
  type        = string
  default     = "postgres:15"
}

variable "postgres_database" {
  description = "PostgreSQL database name"
  type        = string
  default     = "gitea"
}

variable "postgres_user" {
  description = "PostgreSQL username"
  type        = string
  default     = "gitea"
}

variable "postgres_password" {
  description = "PostgreSQL password (optional - only needed when postgres_enabled = true)"
  type        = string
  sensitive   = true
  default     = null
}

variable "gitea_admin_user" {
  description = "Gitea admin username"
  type        = string
  default     = "gitea"
}

variable "gitea_admin_password" {
  description = "Gitea admin password (optional - defaults to 'poc-password-123' for PoC)"
  type        = string
  sensitive   = true
  default     = "poc-password-123"
}

variable "gitea_admin_email" {
  description = "Gitea admin email"
  type        = string
  default     = "admin@gitea.local"
}

variable "storage_class" {
  description = "Kubernetes storage class for persistent volumes"
  type        = string
  default     = "standard"
}

variable "gitea_storage_size" {
  description = "Gitea data storage size"
  type        = string
  default     = "2Gi"  # Minimal size for PoC
}

variable "postgres_storage_size" {
  description = "PostgreSQL data storage size"
  type        = string
  default     = "10Gi"
}

variable "ingress_enabled" {
  description = "Enable ingress for Gitea"
  type        = bool
  default     = false
}

variable "ingress_host" {
  description = "Ingress hostname for Gitea"
  type        = string
  default     = "gitea.example.com"
}

variable "ingress_class" {
  description = "Ingress class name"
  type        = string
  default     = "nginx"
}

variable "cert_manager_enabled" {
  description = "Enable cert-manager for TLS certificates"
  type        = bool
  default     = false
}

variable "cert_manager_issuer" {
  description = "Cert-manager cluster issuer"
  type        = string
  default     = "letsencrypt-prod"
}

variable "gitea_resources" {
  description = "Gitea container resource requests and limits"
  type = object({
    requests = object({
      cpu    = string
      memory = string
    })
    limits = object({
      cpu    = string
      memory = string
    })
  })
  default = {
    requests = {
      cpu    = "50m"   # Minimal CPU for PoC
      memory = "128Mi" # Minimal memory for PoC
    }
    limits = {
      cpu    = "200m"  # Low CPU limit for cost control
      memory = "256Mi" # Low memory limit for cost control
    }
  }
}

variable "postgres_resources" {
  description = "PostgreSQL container resource requests and limits"
  type = object({
    requests = object({
      cpu    = string
      memory = string
    })
    limits = object({
      cpu    = string
      memory = string
    })
  })
  default = {
    requests = {
      cpu    = "100m"
      memory = "256Mi"
    }
    limits = {
      cpu    = "200m"
      memory = "512Mi"
    }
  }
}

variable "labels" {
  description = "Common labels to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "annotations" {
  description = "Common annotations to apply to all resources"
  type        = map(string)
  default     = {}
}