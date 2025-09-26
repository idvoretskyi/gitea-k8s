# Gitea Terraform Module

This directory contains the Terraform module for deploying Gitea on Kubernetes clusters with cost optimization and production-ready configurations.

## 📁 Directory Structure

```
terraform/
└── modules/
    └── gitea/
        ├── main.tf              # Module documentation and overview
        ├── versions.tf          # Terraform and provider requirements
        ├── variables.tf         # Input variables with documentation
        ├── outputs.tf           # Output values for integration
        ├── locals.tf            # Local values and computed configuration
        ├── namespace.tf         # Kubernetes namespace resource
        ├── storage.tf           # Persistent Volume Claims
        ├── secrets.tf           # Kubernetes secrets management
        ├── configmap.tf         # Application configuration
        ├── gitea.tf            # Gitea deployment and service
        ├── postgres.tf         # Optional PostgreSQL deployment
        ├── ingress.tf          # Optional ingress configuration
        ├── manifests/
        │   └── gitea-config.ini # Gitea configuration template
        └── examples/
            └── gke/
                ├── main.tf          # GKE deployment overview
                ├── versions.tf      # Provider requirements
                ├── variables.tf     # GKE-specific variables
                ├── data.tf         # Configuration auto-detection
                ├── locals.tf       # Computed GKE configuration
                ├── providers.tf    # Provider configurations
                ├── gke.tf          # GKE cluster and nodes
                ├── gitea.tf        # Gitea module instantiation
                ├── outputs.tf      # Deployment information
                └── README.md       # GKE example documentation
```

## 🚀 Quick Start

### Using the Module

```hcl
module "gitea" {
  source = "./terraform/modules/gitea"

  namespace        = "gitea-prod"
  postgres_enabled = false  # SQLite for cost optimization
  ingress_enabled  = false  # Use port-forwarding

  # Resource optimization
  gitea_resources = {
    requests = { cpu = "100m", memory = "256Mi" }
    limits   = { cpu = "500m", memory = "512Mi" }
  }
}
```

### Using the GKE Example

```bash
cd terraform/modules/gitea/examples/gke
terraform init
terraform apply
```

## ⚙️ Module Features

- **🏗️ Modular Architecture**: Clean separation of concerns across multiple files
- **💰 Cost Optimized**: Support for minimal resource usage and preemptible instances
- **🗂️ Database Options**: SQLite (cost-effective) or PostgreSQL (production-ready)
- **🔒 Security First**: Non-root containers, secrets management, security contexts
- **📊 Observability**: Health checks, monitoring integration, structured logging
- **🌐 Production Ready**: Ingress with TLS, persistent storage, high availability

## 📋 Module Requirements

- **Terraform**: >= 1.0
- **Kubernetes Provider**: ~> 2.23
- **Kubernetes Cluster**: Any CNCF-compliant cluster
- **kubectl**: Configured for your target cluster

## 🎯 Use Cases

### Development/PoC
```hcl
module "gitea_dev" {
  source = "./terraform/modules/gitea"

  namespace        = "gitea-dev"
  postgres_enabled = false
  ingress_enabled  = false

  gitea_resources = {
    requests = { cpu = "50m", memory = "128Mi" }
    limits   = { cpu = "200m", memory = "256Mi" }
  }
}
```

### Production
```hcl
module "gitea_prod" {
  source = "./terraform/modules/gitea"

  namespace            = "gitea-prod"
  postgres_enabled     = true
  postgres_password    = var.db_password
  ingress_enabled      = true
  ingress_host         = "git.company.com"
  cert_manager_enabled = true

  gitea_resources = {
    requests = { cpu = "500m", memory = "1Gi" }
    limits   = { cpu = "1000m", memory = "2Gi" }
  }
}
```

## 📊 Examples

| Example | Description | Cost | Use Case |
|---------|-------------|------|----------|
| **GKE** | Google Kubernetes Engine | ~$5-8/month | PoC, Development, Production |

More cloud provider examples coming soon!

## 🔗 Related Documentation

- [Main README](../README.md) - Complete project documentation
- [GKE Example](modules/gitea/examples/gke/README.md) - GKE-specific deployment guide
- [Security Guidelines](../SECURITY.md) - Security best practices
- [Module Variables](modules/gitea/variables.tf) - Complete variable reference

## 🤝 Contributing

When contributing to the Terraform module:

1. Follow the modular file organization pattern
2. Add comprehensive variable descriptions
3. Include usage examples in comments
4. Test with the provided examples
5. Update documentation

## 📄 Module License

This Terraform module follows the same MIT license as the main project.

---

For detailed deployment instructions and advanced configuration options, see the [main project README](../README.md).