# Gitea Kubernetes Deployment with Terraform

This repository provides a comprehensive Terraform module for deploying Gitea on Kubernetes clusters, with specific examples for Google Kubernetes Engine (GKE).

## ⚠️ Security Notice

**This repository contains demo configurations with default passwords. Never use these in production!**

- 📖 Read [SECURITY.md](SECURITY.md) before deploying
- 🔒 Change all default passwords in `terraform.tfvars`
- 🛡️ Review security settings for your environment

## Overview

This Terraform module deploys Gitea, a lightweight Git service, on Kubernetes with the following features:

- **Dedicated namespace**: Isolated deployment in a separate namespace
- **PostgreSQL database**: Optional PostgreSQL backend for scalability
- **Persistent storage**: Persistent volumes for data persistence
- **Ingress support**: Optional ingress with TLS termination
- **Resource management**: Configurable resource requests and limits
- **Security**: Security contexts and non-root container execution
- **High availability**: Support for multiple Gitea replicas

## 🚀 Quick Start Options

Choose the deployment option that best fits your needs:

### Option 1: Zero-Configuration Dynamic Deployment (Recommended for PoC/Development)
**🎯 Perfect for demos, PoC, and development environments**

```bash
cd terraform/modules/gitea/examples/gke
./deploy-dynamic.sh
# Choose: 1) PoC/Demo mode
```

**Features:**
- ✅ Auto-detects your gcloud config (project, region, zone)
- ✅ Uses demo password (`poc-password-123`) - **CHANGE FOR PRODUCTION!**
- ✅ Cost-optimized: ~$5-8/month with preemptible e2-micro instances
- ✅ SQLite database (simpler setup)
- ✅ Zero manual configuration needed

### Option 2: Production Dynamic Deployment
**🔧 Perfect for production and team environments**

```bash
cd terraform/modules/gitea/examples/gke
./deploy-dynamic.sh
# Choose: 2) Production mode
```

**Features:**
- ✅ Auto-detects your gcloud config
- ✅ Requires secure passwords (you set them)
- ✅ Full PostgreSQL database
- ✅ External ingress with TLS
- ✅ Production-ready configuration

### Option 3: Manual Configuration
**⚙️ For full control over all settings**

1. **Configure variables**:
   ```bash
   cd terraform/modules/gitea/examples/gke
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your values
   ```

2. **Deploy**:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

📖 **For detailed comparison and guidance, see [DEPLOYMENT-OPTIONS.md](DEPLOYMENT-OPTIONS.md)**

## Architecture

```
┌─────────────────────────────────────────┐
│               Kubernetes Cluster        │
│                                         │
│  ┌─────────────────────────────────────┐│
│  │          gitea namespace            ││
│  │                                     ││
│  │  ┌─────────┐    ┌──────────────┐   ││
│  │  │  Gitea  │────│  PostgreSQL  │   ││
│  │  │  Pod(s) │    │     Pod      │   ││
│  │  └─────────┘    └──────────────┘   ││
│  │       │                 │          ││
│  │  ┌─────────┐    ┌──────────────┐   ││
│  │  │  Gitea  │    │ PostgreSQL   │   ││
│  │  │   PVC   │    │     PVC      │   ││
│  │  └─────────┘    └──────────────┘   ││
│  └─────────────────────────────────────┘│
│                     │                   │
│              ┌──────────────┐           │
│              │   Ingress    │           │
│              │ (Optional)   │           │
│              └──────────────┘           │
└─────────────────────────────────────────┘
```

## Directory Structure

```
terraform/
└── modules/
    └── gitea/
        ├── main.tf                    # Main Terraform configuration
        ├── variables.tf               # Input variables
        ├── outputs.tf                 # Output values
        ├── manifests/
        │   └── gitea-config.ini       # Gitea configuration template
        └── examples/
            └── gke/
                ├── main.tf            # GKE deployment example
                ├── deploy-dynamic.sh  # Zero-config deployment script
                └── terraform.tfvars.example
```

## Prerequisites

1. **Terraform**: Version >= 1.0
2. **kubectl**: Configured to access your Kubernetes cluster  
3. **GCP CLI** (for GKE): Authenticated with appropriate permissions
   ```bash
   gcloud auth application-default login
   gcloud config set project YOUR_PROJECT_ID
   ```

4. **Enable required APIs**:
   ```bash
   gcloud services enable container.googleapis.com
   gcloud services enable compute.googleapis.com
   ```

## Module Usage

### Basic Usage

```hcl
module "gitea" {
  source = "./terraform/modules/gitea"

  namespace = "gitea"

  # Database configuration
  postgres_enabled  = true
  postgres_password = var.postgres_password

  # Admin configuration
  gitea_admin_user     = "admin"
  gitea_admin_password = var.gitea_admin_password
  gitea_admin_email    = "admin@example.com"

  # Storage configuration
  gitea_storage_size    = "20Gi"
  postgres_storage_size = "10Gi"
}
```

### Advanced Configuration

```hcl
module "gitea" {
  source = "./terraform/modules/gitea"

  namespace = "gitea"

  # Gitea configuration
  gitea_image    = "gitea/gitea:1.21"
  gitea_replicas = 2

  # Database configuration
  postgres_enabled  = true
  postgres_password = var.postgres_password

  # Storage configuration
  storage_class         = "fast-ssd"
  gitea_storage_size    = "50Gi"
  postgres_storage_size = "20Gi"

  # Ingress configuration
  ingress_enabled = true
  ingress_host    = "gitea.example.com"
  ingress_class   = "nginx"

  # TLS configuration
  cert_manager_enabled = true
  cert_manager_issuer  = "letsencrypt-prod"
}
```

## Configuration Reference

For detailed configuration options, see the [GKE example README](terraform/modules/gitea/examples/gke/README.md).

## Post-Deployment

### Access Gitea
```bash
# Get external IP (if using LoadBalancer/Ingress)
kubectl get ingress -n gitea

# Or port forward for local access
kubectl port-forward -n gitea svc/gitea 3000:3000
# Navigate to http://localhost:3000
```

### Health Checks
```bash
# Check deployment status
kubectl get all -n gitea

# Check logs
kubectl logs -n gitea deployment/gitea
```

## Troubleshooting

### Common Issues

1. **Pod stuck in Pending**: Check storage class and node resources
   ```bash
   kubectl describe pod -n gitea <pod-name>
   ```

2. **Database connection errors**: Verify PostgreSQL service
   ```bash
   kubectl logs -n gitea deployment/gitea
   ```

3. **Ingress not working**: Check ingress controller and DNS
   ```bash
   kubectl describe ingress -n gitea gitea
   ```

## Security & Production Readiness

- 📖 **Read [SECURITY.md](SECURITY.md)** for production security guidelines
- 🔐 **Change all default passwords** before production use
- 🛡️ **Enable TLS** with cert-manager for HTTPS
- 🔄 **Regular backups** of data and database
- 📊 **Monitor resources** and scale as needed

## Contributing

1. Fork the repository
2. Create a feature branch  
3. Test your changes
4. Submit a pull request

## License

MIT License - see the LICENSE file for details.