# Gitea Kubernetes Deployment with Terraform

A production-ready, modular Terraform module for deploying [Gitea](https://gitea.io/), a lightweight Git service, on Kubernetes clusters with cost optimization and zero-configuration capabilities.

## ⚡ Features

- **🏗️ Modular Architecture**: Clean, organized Terraform modules with separation of concerns
- **💰 Cost-Optimized**: Preemptible instances and minimal resources (~$5-8/month for PoC)
- **🎯 Zero Configuration**: Auto-detects gcloud configuration with smart defaults
- **🗂️ Flexible Database**: Choice between SQLite (cost-effective) and PostgreSQL (production-ready)
- **🔒 Security First**: Security contexts, secrets management, and production hardening
- **📊 Observability**: Health checks, resource monitoring, and logging integration
- **🌐 Ingress Ready**: Optional ingress with TLS certificate management
- **📦 Persistent Storage**: Configurable storage classes and volume sizes

## 📋 Requirements

- Terraform >= 1.0
- kubectl configured for your Kubernetes cluster
- For GKE: `gcloud` CLI configured with appropriate permissions

## 🚀 Quick Start

### Option 1: PoC/Development Deployment (Recommended)

Perfect for testing, demos, and development environments:

```bash
cd terraform/modules/gitea/examples/gke
terraform init
terraform apply
```

**Features:**
- ✅ Auto-detects gcloud config (project/region/zone)
- ✅ Cost-optimized: ~$5-8/month
- ✅ SQLite database (no PostgreSQL overhead)
- ✅ Demo credentials: `admin / poc-password-123`
- ✅ Preemptible e2-small instances

### Option 2: Production Deployment

For production environments with full features:

```bash
cd terraform/modules/gitea/examples/gke
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your production settings
terraform init
terraform apply
```

## 📁 Repository Structure

```
terraform/modules/gitea/
├── main.tf              # Module documentation and requirements
├── versions.tf          # Terraform version constraints
├── variables.tf         # Input variables with documentation
├── outputs.tf           # Output values
├── locals.tf            # Local values and computed configuration
├── namespace.tf         # Kubernetes namespace
├── storage.tf           # Persistent Volume Claims
├── secrets.tf           # Kubernetes secrets
├── configmap.tf         # ConfigMap for Gitea configuration
├── gitea.tf            # Gitea deployment and service
├── postgres.tf         # Optional PostgreSQL deployment
├── ingress.tf          # Optional ingress configuration
├── manifests/
│   └── gitea-config.ini # Gitea configuration template
└── examples/
    └── gke/
        ├── main.tf          # Documentation and overview
        ├── versions.tf      # Provider requirements
        ├── variables.tf     # GKE-specific variables
        ├── data.tf         # Data sources for auto-detection
        ├── locals.tf       # Local values and configuration
        ├── providers.tf    # Provider configurations
        ├── gke.tf          # GKE cluster and node pool
        ├── gitea.tf        # Gitea module instantiation
        ├── outputs.tf      # Deployment outputs
        └── README.md       # GKE example documentation
```

## ⚙️ Configuration

### Core Variables

| Variable | Description | Default | Type |
|----------|-------------|---------|------|
| `namespace` | Kubernetes namespace | `gitea` | string |
| `postgres_enabled` | Enable PostgreSQL | `false` | bool |
| `gitea_replicas` | Number of Gitea replicas | `1` | number |
| `ingress_enabled` | Enable ingress | `false` | bool |
| `gitea_resources` | Resource requests/limits | See variables.tf | object |

### GKE-Specific Variables

| Variable | Description | Default | Type |
|----------|-------------|---------|------|
| `project_id` | GCP Project (auto-detected) | `null` | string |
| `region` | GCP Region (auto-detected) | `null` | string |
| `zone` | GCP Zone (auto-detected) | `null` | string |
| `machine_type` | Node machine type | `e2-small` | string |
| `node_count` | Number of nodes | `1` | number |

## 💾 Database Options

### SQLite (Default - Cost-Effective)
```hcl
postgres_enabled = false
```
- Perfect for PoC and small teams
- No additional database overhead
- Persistent storage via PVC

### PostgreSQL (Production-Ready)
```hcl
postgres_enabled = true
postgres_password = "your-secure-password"
```
- Better for multi-user environments
- Full ACID compliance
- Separate PostgreSQL pod

## 🔒 Security

This module includes several security best practices:

- Non-root container execution
- Resource limits and requests
- Kubernetes secrets for sensitive data
- Security contexts with restricted capabilities
- Optional ingress with TLS termination

⚠️ **Important**: Change default passwords before production use!

## 💰 Cost Optimization

The GKE example includes several cost optimization features:

- **Preemptible Instances**: 80% cost reduction
- **Zonal Clusters**: Cheaper than regional clusters
- **Minimal Resources**: e2-small instances with low resource requests
- **Standard Storage**: Cost-effective persistent disks
- **No Load Balancer**: Uses port-forwarding to avoid LB costs

**Estimated monthly cost: ~$5-8 USD for PoC deployment**

## 📊 Monitoring and Observability

Built-in observability features:

- **Health Checks**: HTTP-based liveness and readiness probes
- **Resource Monitoring**: CPU and memory metrics via Kubernetes
- **Logging**: Container logs accessible via kubectl
- **Labels**: Consistent labeling for resource organization

## 🚀 Accessing Your Deployment

After deployment, use these commands to access Gitea:

```bash
# Connect to cluster (output provides exact command)
gcloud container clusters get-credentials <cluster-name> --zone <zone> --project <project>

# Port forward to access locally
kubectl port-forward -n <namespace> svc/gitea 3000:3000

# Access in browser
open http://localhost:3000
```

Default credentials (PoC mode): `admin / poc-password-123`

## 🧹 Cleanup

To avoid ongoing costs:

```bash
# Stop cluster (keeps data, stops compute costs)
gcloud container clusters resize <cluster-name> --num-nodes=0 --zone=<zone>

# Complete cleanup
terraform destroy
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes following the modular architecture
4. Test with the GKE example
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🔗 Related

- [Gitea Documentation](https://docs.gitea.io/)
- [Terraform Kubernetes Provider](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs)
- [Google Cloud Kubernetes Engine](https://cloud.google.com/kubernetes-engine)

## ⚠️ Security Notice

**This repository contains demo configurations with default passwords. Never use these in production!**

- 📖 Read [SECURITY.md](SECURITY.md) for security guidelines
- 🔒 Change all default passwords in production
- 🛡️ Review security settings for your environment
- 🔐 Use proper secret management in production deployments

---

**Need help?** Check out the [GKE example README](terraform/modules/gitea/examples/gke/README.md) for detailed deployment instructions.