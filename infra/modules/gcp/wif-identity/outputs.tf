# Keyless identity outputs (evidence artifacts, build.mdc §8).

output "pool_name" {
  description = "Workload Identity Pool resource name."
  value       = google_iam_workload_identity_pool.github.name
}

output "provider_name" {
  description = "Workload Identity Pool provider resource name."
  value       = google_iam_workload_identity_pool_provider.github.name
}

output "read_service_account_email" {
  description = "Standing read service account email."
  value       = google_service_account.read.email
}

output "write_service_account_email" {
  description = "Elevated write service account email (null when disabled)."
  value       = one(google_service_account.write[*].email)
}