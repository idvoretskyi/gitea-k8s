#!/bin/bash

# Cost-Optimized Gitea PoC Deployment Script
set -e

echo "🚀 Deploying cost-optimized Gitea PoC on GKE..."
echo ""
echo "⚠️  SECURITY WARNING:"
echo "   This deployment uses demo passwords (poc-password-123)"
echo "   🔒 NEVER use this configuration for production!"
echo "   🔒 Change passwords before exposing to external networks!"
echo ""

# Check prerequisites
if ! command -v gcloud &> /dev/null; then
    echo "❌ gcloud CLI not found. Please install Google Cloud SDK."
    exit 1
fi

if ! command -v terraform &> /dev/null; then
    echo "❌ terraform not found. Please install Terraform."
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl not found. Please install kubectl."
    exit 1
fi

# Prompt for project ID if not set
if [[ -z "${GOOGLE_CLOUD_PROJECT}" ]]; then
    read -p "Enter your GCP Project ID: " PROJECT_ID
    if [[ -z "${PROJECT_ID}" ]]; then
        echo "❌ Project ID is required"
        exit 1
    fi
else
    PROJECT_ID="${GOOGLE_CLOUD_PROJECT}"
fi

echo "📋 Using project: ${PROJECT_ID}"

# Set project
gcloud config set project ${PROJECT_ID}

# Enable required APIs
echo "🔧 Enabling required APIs..."
gcloud services enable container.googleapis.com --quiet
gcloud services enable compute.googleapis.com --quiet

# Check quotas
echo "📊 Checking quotas..."
CURRENT_QUOTA=$(gcloud compute project-info describe --format="value(quotas[?metric=='CPUS'].limit)" --filter="quotas.metric=CPUS AND quotas.region=us-central1")
if [[ ${CURRENT_QUOTA} -lt 1 ]]; then
    echo "⚠️  Warning: You may have insufficient CPU quota in us-central1"
    echo "   Required: 1 vCPU, Current: ${CURRENT_QUOTA}"
    echo "   Consider requesting quota increase or changing region"
fi

# Create terraform.tfvars if it doesn't exist
if [[ ! -f "terraform.tfvars" ]]; then
    echo "📝 Creating terraform.tfvars..."
    cp terraform-poc.tfvars terraform.tfvars
    sed -i.bak "s/your-gcp-project-id/${PROJECT_ID}/g" terraform.tfvars
    rm terraform.tfvars.bak
    echo "✅ terraform.tfvars created with project ID: ${PROJECT_ID}"
fi

# Initialize and deploy with cost-optimized configuration
echo "🏗️  Initializing Terraform..."
terraform init

echo "📋 Planning deployment..."
terraform plan -var-file=terraform.tfvars -out=tfplan

echo "🚀 Applying deployment..."
terraform apply tfplan

# Get cluster credentials
echo "🔑 Configuring kubectl..."
CLUSTER_NAME=$(terraform output -raw cluster_name)
ZONE=$(terraform output -raw zone)
gcloud container clusters get-credentials ${CLUSTER_NAME} --zone ${ZONE}

# Wait for deployment
echo "⏳ Waiting for Gitea deployment..."
kubectl wait --for=condition=available --timeout=300s deployment/gitea -n gitea

# Show access information
echo ""
echo "🎉 Deployment complete!"
echo ""
echo "💰 Estimated cost: ~$6-8 USD/month"
echo ""
echo "📍 Access Gitea:"
echo "   1. Run: kubectl port-forward -n gitea svc/gitea 3000:3000"
echo "   2. Open: http://localhost:3000"
echo "   3. Login with: admin / poc-password-123 (DEMO PASSWORD)"
echo ""
echo "🔧 Useful commands:"
echo "   • Check status: kubectl get pods -n gitea"
echo "   • View logs: kubectl logs -n gitea deployment/gitea"
echo "   • Delete cluster: terraform destroy"
echo ""
echo "⚠️  Note: This uses preemptible instances which may be interrupted."
echo "   For production, consider using standard instances."

# Optional: Start port forwarding
read -p "🌐 Start port forwarding now? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "🌐 Starting port forwarding to http://localhost:3000"
    echo "   Press Ctrl+C to stop"
    kubectl port-forward -n gitea svc/gitea 3000:3000
fi