output "budget_id" {
  description = "ID of the monthly cost budget (evidence artifact). Empty when allow_unattributed is true (C4 guard off)."
  value       = try(one(azurerm_consumption_budget_subscription.monthly[*].id), null)
}

output "budget_name" {
  description = "Name of the monthly cost budget."
  value       = try(one(azurerm_consumption_budget_subscription.monthly[*].name), null)
}

output "cost_allocation_tags" {
  description = "Validated cost-allocation tags (ownership-tracing evidence, C3)."
  value       = merge(var.mandatory_tags, { purpose = "cost-budget" })
}