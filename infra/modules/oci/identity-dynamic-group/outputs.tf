# Keyless identity-split outputs (evidence artifacts, build.mdc §8).

output "read_group_id" {
  description = "Standing read dynamic group OCID."
  value       = oci_identity_dynamic_group.read.id
}

output "read_policy_id" {
  description = "Read policy OCID."
  value       = oci_identity_policy.read.id
}

output "write_group_id" {
  description = "Elevated write dynamic group OCID (null when disabled)."
  value       = one(oci_identity_dynamic_group.write[*].id)
}

output "write_policy_id" {
  description = "Elevated write policy OCID (null when disabled)."
  value       = one(oci_identity_policy.write[*].id)
}