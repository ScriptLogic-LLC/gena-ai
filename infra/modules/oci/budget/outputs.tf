# Budget outputs (evidence artifacts, build.mdc §8).

output "budget_id" {
  description = "Budget OCID (evidence artifact)."
  value       = oci_budget_budget.monthly.id
}

output "budget_name" {
  description = "Budget display name."
  value       = oci_budget_budget.monthly.display_name
}

output "cost_allocation_tags" {
  description = "Validated cost-allocation tags (ownership-tracing evidence, C3)."
  value       = var.freeform_tags
}