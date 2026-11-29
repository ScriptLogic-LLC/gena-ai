output "budget_id" {
  description = "ID of the monthly billing budget (evidence artifact)."
  value       = google_billing_budget.monthly.id
}

output "display_name" {
  description = "Display name of the monthly billing budget."
  value       = google_billing_budget.monthly.display_name
}

output "cost_allocation_labels" {
  description = "Validated cost-allocation labels (ownership-tracing evidence, C3)."
  value       = local.cost_allocation_labels
}