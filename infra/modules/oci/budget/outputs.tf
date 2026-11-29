# Budget outputs (evidence artifacts, build.mdc §8). C4: empty IDs when
# allow_unattributed=true, so unattributed spend is detectable.

output "budget_id" {
  description = "Budget OCID (evidence artifact). Empty when allow_unattributed is true (C4 guard off)."
  value       = try(one(oci_budget_budget.monthly[*].id), null)
}

output "budget_name" {
  description = "Budget display name."
  value       = try(one(oci_budget_budget.monthly[*].display_name), null)
}

output "cost_allocation_tags" {
  description = "Validated cost-allocation tags (ownership-tracing evidence, C3)."
  value       = var.freeform_tags
}