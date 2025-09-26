output "namespace" {
  description = "Kubernetes namespace where Gitea is deployed"
  value       = kubernetes_namespace.gitea.metadata[0].name
}

output "service_name" {
  description = "Gitea service name"
  value       = kubernetes_service.gitea.metadata[0].name
}

output "service_port" {
  description = "Gitea service port"
  value       = kubernetes_service.gitea.spec[0].port[0].port
}

output "postgres_service_name" {
  description = "PostgreSQL service name"
  value       = var.postgres_enabled ? kubernetes_service.postgres[0].metadata[0].name : null
}

output "ingress_hostname" {
  description = "Gitea ingress hostname"
  value       = var.ingress_enabled ? var.ingress_host : null
}

output "gitea_url" {
  description = "Gitea access URL"
  value       = var.ingress_enabled ? "https://${var.ingress_host}" : "http://${kubernetes_service.gitea.metadata[0].name}.${kubernetes_namespace.gitea.metadata[0].name}.svc.cluster.local:${kubernetes_service.gitea.spec[0].port[0].port}"
}