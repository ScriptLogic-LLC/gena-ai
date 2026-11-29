# OCI identity baseline outputs (build.mdc §8).

output "compartment_id" {
  description = "Governance compartment OCID (evidence artifact)."
  value       = oci_identity_compartment.this.id
}

output "policy_id" {
  description = "Identity policy OCID (evidence artifact)."
  value       = oci_identity_policy.deny_baseline.id
}

output "tag_namespace_id" {
  description = "Guardrail tag namespace OCID (evidence artifact)."
  value       = oci_identity_tag_namespace.this.id
}