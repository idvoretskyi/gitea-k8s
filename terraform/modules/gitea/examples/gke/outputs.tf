# Output values for the GKE deployment

output "configuration_summary" {
  description = "Summary of auto-detected and configured values"
  value = {
    project_id     = local.project_id
    region         = local.region
    zone           = local.zone
    cluster_name   = local.cluster_name
    gitea_hostname = local.gitea_hostname
    environment    = var.environment
  }
}

output "cost_optimization" {
  description = "Cost optimization features enabled in this deployment"
  value = {
    preemptible_nodes = true
    machine_type      = var.machine_type
    zonal_cluster     = true
    minimal_storage   = "2Gi"
    sqlite_database   = true
    ingress_disabled  = !var.enable_ingress
    estimated_monthly = "~$5-8 USD"
  }
}

output "access_commands" {
  description = "Commands to access the deployed Gitea instance"
  value = {
    connect_cluster = "gcloud container clusters get-credentials ${local.cluster_name} --zone ${local.zone} --project ${local.project_id}"
    port_forward    = "kubectl port-forward -n gitea-${var.environment} svc/gitea 3000:3000"
    access_url      = "http://localhost:3000"
    demo_login      = "admin / poc-password-123"
  }
}

output "cleanup_commands" {
  description = "Commands for cost management and cleanup"
  value = {
    stop_cluster  = "gcloud container clusters resize ${local.cluster_name} --num-nodes=0 --zone=${local.zone}"
    start_cluster = "gcloud container clusters resize ${local.cluster_name} --num-nodes=${var.node_count} --zone=${local.zone}"
    destroy_all   = "terraform destroy"
  }
}

output "detected_config" {
  description = "Configuration values that were auto-detected from gcloud CLI"
  value = {
    gcloud_project = data.external.gcloud_config.result.project
    gcloud_region  = data.external.gcloud_config.result.region
    gcloud_zone    = data.external.gcloud_config.result.zone
    used_project   = local.project_id
    used_region    = local.region
    used_zone      = local.zone
  }
}