# GCP org-policy-baseline outputs (build.mdc §8).

output "deny_policy_name" {
  description = "IAM deny policy resource name (evidence artifact)."
  value       = google_iam_deny_policy.baseline.name
}

output "org_policy_names" {
  description = "Org Policy resources created (evidence artifact)."
  value = [
    google_org_policy_policy.disable_sa_key_creation.name,
    google_org_policy_policy.require_shielded_vm.name,
    google_org_policy_policy.uniform_bucket_level_access.name,
    google_org_policy_policy.allowed_member_domains.name,
  ]
}