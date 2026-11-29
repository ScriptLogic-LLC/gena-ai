output "budget_id" {
  description = "ID of the monthly cost budget (evidence artifact)."
  value       = azurerm_consumption_budget_subscription.monthly.id
}

output "budget_name" {
  description = "Name of the monthly cost budget."
  value       = azurerm_consumption_budget_subscription.monthly.name
}

output "cost_allocation_tags" {
  description = "Validated cost-allocation tags (ownership-tracing evidence, C3)."
  value       = merge(var.mandatory_tags, { purpose = "cost-budget" })
}