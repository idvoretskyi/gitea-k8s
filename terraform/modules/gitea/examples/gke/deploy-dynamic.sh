#!/bin/bash

# Dynamic Gitea Deployment Script - No Hardcoded Values!
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Dynamic Gitea Deployment - Zero Hardcoded Values!${NC}"
echo ""

# Function to detect gcloud configuration
detect_gcloud_config() {
    echo -e "${BLUE}🔍 Detecting gcloud configuration...${NC}"

    # Check if gcloud is configured
    if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" 2>/dev/null | grep -q "@"; then
        echo -e "${RED}❌ No active gcloud authentication found.${NC}"
        echo "   Please run: gcloud auth login"
        exit 1
    fi

    # Detect current project
    DETECTED_PROJECT=$(gcloud config get project 2>/dev/null || echo "")
    if [[ -z "$DETECTED_PROJECT" ]]; then
        echo -e "${YELLOW}⚠️  No default project set in gcloud config${NC}"
        echo "   Available projects:"
        gcloud projects list --format="table(projectId,name)" --limit=10
        read -p "   Enter project ID to use: " DETECTED_PROJECT
        if [[ -z "$DETECTED_PROJECT" ]]; then
            echo -e "${RED}❌ Project ID is required${NC}"
            exit 1
        fi
        gcloud config set project "$DETECTED_PROJECT"
    fi

    # Detect region and zone
    DETECTED_REGION=$(gcloud config get compute/region 2>/dev/null || echo "")
    DETECTED_ZONE=$(gcloud config get compute/zone 2>/dev/null || echo "")

    # If no region set, suggest cheapest options
    if [[ -z "$DETECTED_REGION" ]]; then
        echo -e "${YELLOW}⚠️  No default region set. Suggesting cost-effective regions:${NC}"
        echo "   us-central1  (Iowa, USA) - Cheapest"
        echo "   us-east1     (S. Carolina, USA)"
        echo "   us-west1     (Oregon, USA)"
        read -p "   Enter region [us-central1]: " INPUT_REGION
        DETECTED_REGION="${INPUT_REGION:-us-central1}"
        gcloud config set compute/region "$DETECTED_REGION"
    fi

    # Auto-derive zone if not set
    if [[ -z "$DETECTED_ZONE" ]]; then
        DETECTED_ZONE="${DETECTED_REGION}-a"
        gcloud config set compute/zone "$DETECTED_ZONE"
    fi

    echo -e "${GREEN}✅ Configuration detected:${NC}"
    echo "   Project: $DETECTED_PROJECT"
    echo "   Region:  $DETECTED_REGION"
    echo "   Zone:    $DETECTED_ZONE"
    echo ""
}

# Function to choose deployment type
choose_deployment_type() {
    echo -e "${BLUE}📋 Choose deployment type:${NC}"
    echo "   1) PoC/Demo (no passwords needed, ultra-cheap)"
    echo "   2) Production (requires passwords, full features)"
    echo ""
    read -p "   Select [1]: " DEPLOYMENT_TYPE
    DEPLOYMENT_TYPE="${DEPLOYMENT_TYPE:-1}"

    case $DEPLOYMENT_TYPE in
        1)
            TERRAFORM_FILE="main-cost-optimized-dynamic.tf"
            TFVARS_EXAMPLE="terraform-poc-dynamic.tfvars.example"
            DEPLOYMENT_NAME="PoC"
            REQUIRES_PASSWORDS=false
            ;;
        2)
            TERRAFORM_FILE="main-dynamic.tf"
            TFVARS_EXAMPLE="terraform-dynamic.tfvars.example"
            DEPLOYMENT_NAME="Production"
            REQUIRES_PASSWORDS=true
            ;;
        *)
            echo -e "${RED}❌ Invalid selection${NC}"
            exit 1
            ;;
    esac

    echo -e "${GREEN}✅ Selected: $DEPLOYMENT_NAME deployment${NC}"
    echo ""
}

# Function to handle terraform configuration
setup_terraform_config() {
    # Copy main.tf from selected template
    if [[ ! -f "$TERRAFORM_FILE" ]]; then
        echo -e "${RED}❌ Template file $TERRAFORM_FILE not found${NC}"
        exit 1
    fi

    cp "$TERRAFORM_FILE" main.tf
    echo -e "${GREEN}✅ Terraform configuration: $TERRAFORM_FILE${NC}"

    # Handle terraform.tfvars
    if [[ ! -f "terraform.tfvars" ]]; then
        if [[ "$REQUIRES_PASSWORDS" == "true" ]]; then
            echo -e "${YELLOW}🔐 Creating terraform.tfvars for password configuration...${NC}"
            cp "$TFVARS_EXAMPLE" terraform.tfvars
            echo ""
            echo -e "${RED}⚠️  IMPORTANT: Edit terraform.tfvars and set secure passwords!${NC}"
            echo "   File: $(pwd)/terraform.tfvars"
            echo ""
            read -p "Press Enter after setting passwords to continue..."
        else
            # For PoC, create minimal tfvars or use defaults
            echo "# PoC deployment - all values auto-detected" > terraform.tfvars
            echo -e "${GREEN}✅ Using auto-detected configuration (no passwords needed)${NC}"
        fi
    else
        echo -e "${GREEN}✅ Using existing terraform.tfvars${NC}"
    fi
}

# Function to validate and enable APIs
setup_gcp_apis() {
    echo -e "${BLUE}🔧 Ensuring required APIs are enabled...${NC}"

    REQUIRED_APIS=(
        "container.googleapis.com"
        "compute.googleapis.com"
    )

    for API in "${REQUIRED_APIS[@]}"; do
        if gcloud services list --enabled --filter="name:$API" --format="value(name)" | grep -q "$API"; then
            echo "   ✅ $API"
        else
            echo "   🔄 Enabling $API..."
            gcloud services enable "$API" --quiet
        fi
    done
    echo ""
}

# Function to check quotas
check_quotas() {
    echo -e "${BLUE}📊 Checking resource quotas...${NC}"

    # Check CPU quota in the region
    CPU_QUOTA=$(gcloud compute project-info describe \
        --format="value(quotas[?metric=='CPUS' && region=='$DETECTED_REGION'].limit)" \
        2>/dev/null || echo "0")

    if [[ "$CPU_QUOTA" -lt 4 ]]; then
        echo -e "${YELLOW}⚠️  Warning: Low CPU quota in $DETECTED_REGION ($CPU_QUOTA vCPUs)${NC}"
        echo "   This might prevent cluster creation."
        echo "   Consider requesting quota increase or changing region."
        echo ""
        read -p "Continue anyway? [y/N]: " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    else
        echo -e "${GREEN}✅ Sufficient quota available${NC}"
    fi
    echo ""
}

# Main execution
echo -e "${BLUE}🔍 Prerequisites check...${NC}"

# Check required tools
MISSING_TOOLS=()
if ! command -v gcloud &> /dev/null; then MISSING_TOOLS+=("gcloud"); fi
if ! command -v terraform &> /dev/null; then MISSING_TOOLS+=("terraform"); fi
if ! command -v kubectl &> /dev/null; then MISSING_TOOLS+=("kubectl"); fi

if [[ ${#MISSING_TOOLS[@]} -ne 0 ]]; then
    echo -e "${RED}❌ Missing required tools: ${MISSING_TOOLS[*]}${NC}"
    echo "   Install from:"
    echo "   - gcloud: https://cloud.google.com/sdk/docs/install"
    echo "   - terraform: https://terraform.io/downloads"
    echo "   - kubectl: https://kubernetes.io/docs/tasks/tools/"
    exit 1
fi

echo -e "${GREEN}✅ All required tools found${NC}"
echo ""

# Execute main functions
detect_gcloud_config
choose_deployment_type
setup_terraform_config
setup_gcp_apis
check_quotas

# Deploy with Terraform
echo -e "${BLUE}🏗️  Deploying with Terraform...${NC}"
echo ""

terraform init
echo ""

echo -e "${BLUE}📋 Planning deployment...${NC}"
terraform plan -out=tfplan
echo ""

echo -e "${BLUE}🚀 Applying deployment...${NC}"
terraform apply tfplan
echo ""

# Post-deployment information
echo -e "${GREEN}🎉 Deployment completed successfully!${NC}"
echo ""

# Get dynamic outputs
echo -e "${BLUE}📋 Configuration Summary:${NC}"
terraform output configuration_summary
echo ""

if [[ "$DEPLOYMENT_NAME" == "PoC" ]]; then
    echo -e "${BLUE}💰 Cost Optimization:${NC}"
    terraform output cost_optimization
    echo ""
fi

echo -e "${BLUE}🌐 Access Information:${NC}"
terraform output access_commands
echo ""

echo -e "${BLUE}🛠️  Management Commands:${NC}"
terraform output cleanup_commands
echo ""

echo -e "${BLUE}🔍 Auto-Detection Results:${NC}"
terraform output detected_config
echo ""

# Configure kubectl
CLUSTER_NAME=$(terraform output -raw configuration_summary | jq -r '.cluster_name')
REGION_OR_ZONE=$(terraform output -raw configuration_summary | jq -r '.zone // .region')
PROJECT_ID=$(terraform output -raw configuration_summary | jq -r '.project_id')

echo -e "${BLUE}🔑 Configuring kubectl...${NC}"
if [[ "$TERRAFORM_FILE" == *"cost-optimized"* ]]; then
    # Zonal cluster
    gcloud container clusters get-credentials "$CLUSTER_NAME" --zone "$REGION_OR_ZONE" --project "$PROJECT_ID"
else
    # Regional cluster
    gcloud container clusters get-credentials "$CLUSTER_NAME" --region "$REGION_OR_ZONE" --project "$PROJECT_ID"
fi

echo ""
echo -e "${GREEN}✅ Kubectl configured successfully!${NC}"
echo ""

# Wait for deployment
NAMESPACE=$(terraform output -raw configuration_summary | jq -r '.environment' | sed 's/^/gitea-/')
echo -e "${BLUE}⏳ Waiting for Gitea deployment in namespace: $NAMESPACE...${NC}"
kubectl wait --for=condition=available --timeout=300s deployment/gitea -n "$NAMESPACE"

echo ""
echo -e "${GREEN}🎊 All done! Your dynamic Gitea deployment is ready!${NC}"
echo ""

if [[ "$DEPLOYMENT_NAME" == "PoC" ]]; then
    echo -e "${YELLOW}⚠️  Security Notice:${NC}"
    echo "   This is a PoC deployment with demo credentials"
    echo "   Login: admin / poc-password-123"
    echo "   🔒 Change passwords before external access!"
    echo ""
fi

echo -e "${BLUE}📖 Next Steps:${NC}"
echo "   1. Run: kubectl port-forward -n $NAMESPACE svc/gitea 3000:3000"
echo "   2. Open: http://localhost:3000"
echo "   3. Enjoy your zero-configuration Gitea deployment!"
echo ""

# Optional: Start port forwarding
read -p "🌐 Start port forwarding now? [y/N]: " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${GREEN}🌐 Starting port forwarding to http://localhost:3000${NC}"
    echo -e "${YELLOW}   Press Ctrl+C to stop${NC}"
    kubectl port-forward -n "$NAMESPACE" svc/gitea 3000:3000
fi