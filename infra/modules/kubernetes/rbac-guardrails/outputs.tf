# Kubernetes RBAC outputs (evidence artifacts, build.mdc §8).

output "read_service_account" {
  description = "Read service account name."
  value       = kubernetes_service_account_v1.read.metadata[0].name
}

output "read_cluster_role" {
  description = "Read ClusterRole name."
  value       = kubernetes_cluster_role_v1.read.metadata[0].name
}

output "deny_default_network_policy" {
  description = "Deny-default NetworkPolicy name."
  value       = kubernetes_network_policy_v1.deny_default.metadata[0].name
}