# OCI alarm outputs (evidence artifacts, build.mdc §8).

output "alarm_id" {
  description = "Monitoring alarm ID."
  value       = oci_monitoring_alarm.cpu.id
}
