# GKE Gitea Deployment Example

This example demonstrates how to deploy Gitea on Google Kubernetes Engine (GKE) with cost optimization and zero-configuration capabilities.

## Features

- **🎯 Zero Configuration**: Auto-detects gcloud project, region, and zone
- **💰 Cost Optimized**: ~$5-8/month with preemptible instances and minimal resources
- **🗂️ SQLite Database**: No PostgreSQL overhead for PoC deployments
- **🏗️ Modular Architecture**: Clean, organized Terraform files
- **🔒 Secure by Default**: Security contexts and best practices

## Quick Start

1. **Prerequisites**:
   ```bash
   # Ensure gcloud is configured
   gcloud auth application-default login
   gcloud config set project YOUR_PROJECT_ID
   gcloud config set compute/zone YOUR_PREFERRED_ZONE
   ```

2. **Deploy**:
   ```bash
   terraform init
   terraform apply
   ```

3. **Access**:
   ```bash
   # Use the output commands to connect and access
   terraform output access_commands
   ```

## Architecture

```
┌─────────────────────────────────────┐
│ GKE Cluster (Zonal)                 │
│ ┌─────────────────────────────────┐ │
│ │ Node Pool (e2-small, preemptible│ │
│ │ ┌─────────────────────────────┐ │ │
│ │ │ Gitea Namespace             │ │ │
│ │ │ ├── Gitea Pod              │ │ │
│ │ │ ├── PVC (2Gi)              │ │ │
│ │ │ ├── ConfigMap              │ │ │
│ │ │ ├── Secret                 │ │ │
│ │ │ └── Service (ClusterIP)    │ │ │
│ │ └─────────────────────────────┘ │ │
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
```

## Cost Optimization Features

- **Preemptible Instances**: 80% cost reduction
- **Zonal Cluster**: Avoid regional cluster overhead
- **Minimal Machine Type**: e2-small instances
- **SQLite Database**: No separate database pod
- **Standard Storage**: Cost-effective persistent disks
- **No Load Balancer**: Port-forwarding for access

## Configuration

All configuration is handled through Terraform variables. Key defaults:

```hcl
machine_type = "e2-small"        # Cost-optimized instance type
node_count   = 1                 # Minimal node count
postgres_enabled = false         # Use SQLite for cost savings
enable_ingress = false           # Avoid LoadBalancer costs
```

## File Structure

```
gke/
├── main.tf          # Documentation and overview
├── versions.tf      # Provider requirements
├── variables.tf     # Input variables with defaults
├── data.tf         # Auto-detection data sources
├── locals.tf       # Computed configuration
├── providers.tf    # Provider configurations
├── gke.tf          # GKE cluster resources
├── gitea.tf        # Gitea module instantiation
├── outputs.tf      # Deployment information
└── README.md       # This file
```

## Outputs

After deployment, you'll receive:

- **Configuration Summary**: Auto-detected values used
- **Cost Optimization**: Features enabled for cost savings
- **Access Commands**: How to connect and access Gitea
- **Cleanup Commands**: Cost management and cleanup options

## Security Notes

- Default demo password: `admin / poc-password-123`
- **⚠️ Change for production use!**
- Uses non-root containers and security contexts
- Secrets managed through Kubernetes secrets

## Cleanup

```bash
# Stop cluster (preserves data, stops compute costs)
gcloud container clusters resize CLUSTER_NAME --num-nodes=0 --zone=ZONE

# Complete cleanup
terraform destroy
```

For more details, see the main [README](../../../../../README.md).