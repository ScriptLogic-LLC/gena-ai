output "budget_id" {
  description = "ID of the monthly cost budget (evidence artifact)."
  value       = azurerm_consumption_budget_subscription.monthly.id
}

output "budget_name" {
  description = "Name of the monthly cost budget."
  value       = azurerm_consumption_budget_subscription.monthly.name
}