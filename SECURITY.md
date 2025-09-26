# Security Guidelines

## 🔐 Before Using This Repository

**⚠️ IMPORTANT: This repository contains demo configurations. Never use default passwords or demo credentials in production!**

## 🚨 Security Checklist

### Before Deployment

- [ ] **Change all default passwords** in `terraform.tfvars`
- [ ] **Review and customize** all security settings
- [ ] **Use strong passwords** (minimum 16 characters, mixed case, numbers, symbols)
- [ ] **Enable TLS/HTTPS** for production deployments
- [ ] **Review firewall rules** and network policies
- [ ] **Use dedicated service accounts** with minimal permissions
- [ ] **Enable audit logging** for production clusters

### Terraform Security

#### ✅ Safe Practices
```bash
# Use terraform.tfvars for sensitive values
echo 'postgres_password = "your-secure-password-here"' >> terraform.tfvars
echo 'gitea_admin_password = "your-admin-password-here"' >> terraform.tfvars

# Never commit terraform.tfvars to git
git add terraform.tfvars.example  # ✅ Good - example file
git add terraform.tfvars          # ❌ BAD - contains secrets
```

#### ❌ Unsafe Practices
```bash
# Never hardcode secrets in .tf files
resource "kubernetes_secret" "bad_example" {
  data = {
    password = "hardcoded-password"  # ❌ DON'T DO THIS
  }
}
```

### GCP Security

#### Service Account Permissions
Use minimal required permissions:

```bash
# Create dedicated service account
gcloud iam service-accounts create gitea-terraform-sa

# Assign minimal roles
gcloud projects add-iam-policy-binding $PROJECT_ID \
  --member="serviceAccount:gitea-terraform-sa@$PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/container.developer"
```

#### Network Security
```hcl
# Enable private cluster for production
private_cluster_config {
  enable_private_nodes    = true
  enable_private_endpoint = false
  master_ipv4_cidr_block  = "172.16.0.0/28"
}

# Restrict authorized networks
master_authorized_networks_config {
  cidr_blocks {
    cidr_block   = "YOUR_OFFICE_IP/32"
    display_name = "office"
  }
}
```

## 🛡️ Production Hardening

### Kubernetes Security

1. **Enable Network Policies**:
   ```yaml
   apiVersion: networking.k8s.io/v1
   kind: NetworkPolicy
   metadata:
     name: gitea-network-policy
     namespace: gitea
   spec:
     podSelector:
       matchLabels:
         app.kubernetes.io/name: gitea
     policyTypes:
     - Ingress
     - Egress
   ```

2. **Pod Security Standards**:
   ```yaml
   apiVersion: v1
   kind: Namespace
   metadata:
     name: gitea
     labels:
       pod-security.kubernetes.io/enforce: restricted
       pod-security.kubernetes.io/audit: restricted
       pod-security.kubernetes.io/warn: restricted
   ```

3. **Resource Limits**:
   ```hcl
   gitea_resources = {
     requests = {
       cpu    = "100m"
       memory = "256Mi"
     }
     limits = {
       cpu    = "1000m"  # Prevent resource exhaustion
       memory = "1Gi"    # Prevent memory leaks
     }
   }
   ```

### Application Security

1. **Enable TLS**:
   ```hcl
   cert_manager_enabled = true
   cert_manager_issuer  = "letsencrypt-prod"
   ```

2. **Database Security**:
   ```hcl
   # Use strong PostgreSQL password
   postgres_password = var.postgres_password  # Set via terraform.tfvars

   # Enable SSL for database connections
   postgres_ssl_mode = "require"
   ```

3. **Backup Encryption**:
   ```bash
   # Encrypt backups
   kubectl create secret generic backup-encryption-key \
     --from-literal=key=$(openssl rand -base64 32) \
     -n gitea
   ```

## 🔍 Security Monitoring

### Audit Logging
```bash
# Enable GKE audit logs
gcloud container clusters update CLUSTER_NAME \
  --enable-cloud-logging \
  --logging=SYSTEM_COMPONENTS,WORKLOADS,API_SERVER
```

### Monitoring
```bash
# Check for security events
kubectl get events -n gitea --sort-by=.metadata.creationTimestamp

# Monitor resource usage
kubectl top pods -n gitea
kubectl top nodes
```

## 🚫 Never Commit These Files

- `terraform.tfvars` (contains secrets)
- `*.tfstate` (may contain sensitive data)
- Service account JSON files
- Private keys or certificates
- Kubeconfig files
- `.env` files with credentials

## 📝 Incident Response

### If Secrets Are Compromised

1. **Immediate Actions**:
   ```bash
   # Rotate all passwords immediately
   kubectl delete secret gitea-secret -n gitea
   terraform apply -var="postgres_password=NEW_PASSWORD"

   # Check access logs
   kubectl logs -n gitea deployment/gitea | grep -i "login\|auth"
   ```

2. **Revoke Access**:
   ```bash
   # Revoke service account keys
   gcloud iam service-accounts keys list \
     --iam-account=SERVICE_ACCOUNT_EMAIL
   gcloud iam service-accounts keys delete KEY_ID \
     --iam-account=SERVICE_ACCOUNT_EMAIL
   ```

## 🔧 Security Testing

### Vulnerability Scanning
```bash
# Scan container images
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
  -v $HOME/Library/Caches:/root/.cache/ aquasec/trivy \
  image gitea/gitea:1.21

# Check Kubernetes configuration
kubectl run -it --rm --restart=Never security-scan \
  --image=aquasec/kubectl-who-can -- who-can get secrets
```

### Penetration Testing
Consider using tools like:
- **kube-hunter**: Kubernetes security scanner
- **Polaris**: Kubernetes configuration validation
- **Falco**: Runtime security monitoring

## 📚 Security Resources

- [CIS Kubernetes Benchmark](https://www.cisecurity.org/benchmark/kubernetes)
- [OWASP Kubernetes Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Kubernetes_Security_Cheat_Sheet.html)
- [GKE Security Best Practices](https://cloud.google.com/kubernetes-engine/docs/how-to/hardening-your-cluster)
- [Gitea Security Advisories](https://github.com/go-gitea/gitea/security/advisories)

## 🆘 Report Security Issues

If you discover a security vulnerability in this repository:

1. **DO NOT** create a public issue
2. **DO NOT** commit fixes to public branches
3. **DO** contact the maintainers privately
4. **DO** provide detailed information about the vulnerability

---

**Remember**: Security is a shared responsibility. Always follow the principle of least privilege and defense in depth!