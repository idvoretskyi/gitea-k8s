# Gitea Terraform Module

Terraform module for deploying Gitea on Kubernetes with cost optimization.

## Quick Start

Use the module in your Terraform:

```hcl
module "gitea" {
  source = "./terraform/modules/gitea"

  namespace        = "gitea"
  postgres_enabled = false  # SQLite for cost savings
  ingress_enabled  = false  # Use port-forwarding
}
```

Or deploy the GKE example:

```bash
cd terraform/modules/gitea/examples/gke
terraform init && terraform apply
```

## Features

- **💰 Cost Optimized**: ~$5-8/month with preemptible instances
- **🗂️ Database Options**: SQLite (cheap) or PostgreSQL (production)
- **🔒 Secure**: Non-root containers, secrets management
- **🏗️ Modular**: Clean file organization

## Structure

```
terraform/modules/gitea/
├── *.tf                 # Modular Terraform files
├── manifests/           # Configuration templates
└── examples/gke/        # GKE deployment example
```

## Configuration

### Development
```hcl
postgres_enabled = false
gitea_resources = {
  requests = { cpu = "50m", memory = "128Mi" }
  limits   = { cpu = "200m", memory = "256Mi" }
}
```

### Production
```hcl
postgres_enabled = true
postgres_password = var.db_password
ingress_enabled = true
ingress_host = "git.company.com"
```

## Requirements

- Terraform >= 1.0
- Kubernetes cluster
- kubectl configured

## Examples

| Provider | Cost | Guide |
|----------|------|-------|
| **GKE** | ~$5-8/month | [examples/gke/](modules/gitea/examples/gke/) |

## Documentation

- [Main README](../README.md) - Project overview
- [GKE Example](modules/gitea/examples/gke/README.md) - GKE deployment
- [Variables](modules/gitea/variables.tf) - Configuration options