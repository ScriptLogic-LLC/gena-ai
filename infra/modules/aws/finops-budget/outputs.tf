output "budget_id" {
  description = "ID of the monthly cost budget (evidence artifact). Empty when allow_unattributed is true (C4 guard off)."
  value       = try(one(aws_budgets_budget.monthly[*].id), null)
}

output "budget_name" {
  description = "Name of the monthly cost budget."
  value       = try(one(aws_budgets_budget.monthly[*].name), null)
}

output "anomaly_monitor_arn" {
  description = "ARN of the Cost Explorer anomaly monitor (when enabled)."
  value       = one(aws_ce_anomaly_monitor.service[*].arn)
}

output "cost_allocation_tags" {
  description = "Validated cost-allocation tags (ownership-tracing evidence, C3)."
  value       = merge(var.mandatory_tags, { purpose = "finops-budget" })
}

# C4: cost-center enforcement — cost-allocation tag keys the budget spend
# is attributed to in Cost Explorer.
output "cost_allocation_tag_keys" {
  description = "Cost-allocation tag keys enforced for the budget (C4 cost-center dimension). Verbatim root keys (hyphenated) — these are the aws_ce_cost_allocation_tag keys."
  value       = var.required_tags
}