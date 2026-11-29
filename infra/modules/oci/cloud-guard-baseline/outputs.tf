# Cloud Guard outputs (evidence artifacts, build.mdc §8).

output "configuration_id" {
  description = "Cloud Guard tenancy configuration OCID."
  value       = oci_cloud_guard_cloud_guard_configuration.this.id
}

output "target_id" {
  description = "Cloud Guard target OCID (evidence artifact)."
  value       = oci_cloud_guard_target.this.id
}