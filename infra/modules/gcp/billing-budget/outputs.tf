output "budget_id" {
  description = "ID of the monthly billing budget (evidence artifact). Empty when allow_unattributed is true (C4 guard off)."
  value       = try(one(google_billing_budget.monthly[*].id), null)
}

output "display_name" {
  description = "Display name of the monthly billing budget."
  value       = try(one(google_billing_budget.monthly[*].display_name), null)
}

output "cost_allocation_labels" {
  description = "Validated cost-allocation labels (ownership-tracing evidence, C3)."
  value       = local.cost_allocation_labels
}