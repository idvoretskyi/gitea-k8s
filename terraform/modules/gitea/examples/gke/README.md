# GKE Deployment Example

This example demonstrates how to deploy Gitea on Google Kubernetes Engine (GKE) using Terraform.

## Prerequisites

1. **Google Cloud SDK**: Install and authenticate
   ```bash
   gcloud auth application-default login
   gcloud config set project YOUR_PROJECT_ID
   ```

2. **Enable required APIs**:
   ```bash
   gcloud services enable container.googleapis.com
   gcloud services enable compute.googleapis.com
   ```

3. **Terraform**: Version >= 1.0

## Quick Deployment

1. **Clone and navigate**:
   ```bash
   git clone <repository-url>
   cd gitea-k8s/terraform/modules/gitea/examples/gke
   ```

2. **Configure variables**:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

   Edit the variables:
   ```hcl
   project_id     = "your-gcp-project-id"
   region         = "us-central1"
   cluster_name   = "gitea-cluster"
   node_count     = 3
   machine_type   = "e2-standard-4"
   gitea_hostname = "gitea.yourdomain.com"
   ```

3. **Deploy**:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

## Architecture Details

### GKE Cluster Configuration

- **Node Pool**: Managed node pool with auto-repair and auto-upgrade
- **Workload Identity**: Enabled for secure service account binding
- **Network Policy**: Enabled for enhanced security
- **Monitoring**: Google Cloud Operations suite integration

### Resource Configuration

- **Machine Type**: e2-standard-4 (4 vCPU, 16 GB RAM)
- **Node Count**: 3 nodes for high availability
- **Storage**: Standard persistent disks with SSD performance

### Networking

- **Ingress**: Google Cloud Load Balancer (GCE ingress class)
- **TLS**: Automatic certificate management with cert-manager
- **DNS**: Configure your domain to point to the load balancer IP

## Post-Deployment Steps

1. **Configure kubectl**:
   ```bash
   gcloud container clusters get-credentials gitea-cluster --region us-central1
   ```

2. **Check deployment status**:
   ```bash
   kubectl get pods -n gitea
   kubectl get svc -n gitea
   kubectl get ingress -n gitea
   ```

3. **Get external IP**:
   ```bash
   kubectl get ingress -n gitea gitea -o jsonpath='{.status.loadBalancer.ingress[0].ip}'
   ```

4. **Configure DNS**:
   - Point your domain to the external IP
   - Wait for DNS propagation

## Configuration Options

### Environment-specific Variables

```hcl
# Development
machine_type = "e2-medium"
node_count   = 1

# Production
machine_type = "e2-standard-4"
node_count   = 3
```

### Cost Optimization

For development environments:

```hcl
# Use preemptible instances
node_config {
  preemptible  = true
  machine_type = "e2-medium"
}

# Smaller storage
gitea_storage_size    = "5Gi"
postgres_storage_size = "5Gi"
```

## Monitoring and Logging

### Google Cloud Operations

The cluster is configured with:
- **Logging**: System components and workloads
- **Monitoring**: Comprehensive metrics collection
- **Workload Identity**: Secure service account integration

### Access Logs

```bash
# GKE cluster logs
gcloud logging read "resource.type=gke_cluster AND resource.labels.cluster_name=gitea-cluster"

# Application logs
kubectl logs -n gitea deployment/gitea --follow
kubectl logs -n gitea deployment/postgres --follow
```

## Security Best Practices

1. **Service Account**: Dedicated service account with minimal permissions
2. **Network Policies**: Restrict pod-to-pod communication
3. **Workload Identity**: Secure access to Google Cloud APIs
4. **Private Cluster**: Consider using private GKE clusters for production

### Enable Private Cluster

```hcl
resource "google_container_cluster" "gitea_cluster" {
  # ... other configuration

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }

  ip_allocation_policy {
    cluster_ipv4_cidr_block  = "10.1.0.0/16"
    services_ipv4_cidr_block = "10.2.0.0/16"
  }
}
```

## Backup and Disaster Recovery

### Automated Backups

1. **Database backups**:
   ```bash
   # Create a backup job
   kubectl create job --from=cronjob/postgres-backup postgres-backup-manual -n gitea
   ```

2. **Persistent disk snapshots**:
   ```bash
   gcloud compute disks snapshot <disk-name> \
     --snapshot-names=gitea-backup-$(date +%Y%m%d-%H%M%S) \
     --zone=us-central1-a
   ```

### Restore Procedures

1. **From disk snapshot**:
   ```bash
   gcloud compute disks create gitea-restored \
     --source-snapshot=gitea-backup-20231201-120000 \
     --zone=us-central1-a
   ```

## Cost Estimation

Approximate monthly costs (us-central1):

| Component | Configuration | Cost (USD/month) |
|-----------|---------------|------------------|
| GKE Cluster | 3 x e2-standard-4 | ~$150 |
| Persistent Disks | 30Gi standard | ~$1.20 |
| Load Balancer | 1 external IP | ~$18 |
| **Total** | | **~$170** |

*Prices may vary by region and are subject to change.*

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete all data. Ensure you have backups before destroying.

## Troubleshooting

### Common Issues

1. **Insufficient quota**:
   ```bash
   gcloud compute project-info describe --project=PROJECT_ID
   # Check quotas and request increases if needed
   ```

2. **Node pool creation fails**:
   - Check service account permissions
   - Verify API enablement
   - Check regional resource availability

3. **Ingress not getting external IP**:
   ```bash
   kubectl describe ingress -n gitea gitea
   # Check ingress controller status and load balancer configuration
   ```

### Debug Commands

```bash
# Cluster information
kubectl cluster-info
gcloud container clusters describe gitea-cluster --region us-central1

# Node status
kubectl get nodes -o wide
kubectl describe node <node-name>

# Network policies
kubectl get networkpolicies -n gitea
```

## Next Steps

1. **Configure monitoring**: Set up Grafana and Prometheus
2. **Enable backups**: Implement automated backup strategies
3. **Security hardening**: Apply additional security policies
4. **Performance tuning**: Optimize resource allocations based on usage