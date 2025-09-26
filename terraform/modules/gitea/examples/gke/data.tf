# Data sources for auto-detecting configuration

# Google Cloud configuration from gcloud CLI
data "google_client_config" "default" {}

data "google_project" "current" {}

# External data source to read gcloud configuration directly
# This provides more reliable detection than provider data sources
data "external" "gcloud_config" {
  program = ["sh", "-c", <<-EOT
    REGION=$(gcloud config get compute/region 2>/dev/null || echo "")
    ZONE=$(gcloud config get compute/zone 2>/dev/null || echo "")
    PROJECT=$(gcloud config get project 2>/dev/null || echo "")

    cat <<EOF
{
  "region": "$REGION",
  "zone": "$ZONE",
  "project": "$PROJECT"
}
EOF
  EOT
  ]
}