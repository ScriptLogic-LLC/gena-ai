# Azure Monitor outputs (evidence artifacts, build.mdc §8).

output "action_group_id" {
  description = "Action group ID."
  value       = azurerm_monitor_action_group.this.id
}

output "metric_alert_id" {
  description = "Metric alert ID."
  value       = azurerm_monitor_metric_alert.cpu.id
}
