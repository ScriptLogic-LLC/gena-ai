# GCP alert outputs (evidence artifacts, build.mdc §8).

output "alert_policy_id" {
  description = "Monitoring alert policy ID."
  value       = google_monitoring_alert_policy.cpu.id
}

output "notification_channel_id" {
  description = "Monitoring notification channel ID."
  value       = google_monitoring_notification_channel.email.id
}
