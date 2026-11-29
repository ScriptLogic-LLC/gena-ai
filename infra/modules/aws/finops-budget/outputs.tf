output "budget_id" {
  description = "ID of the monthly cost budget (evidence artifact)."
  value       = aws_budgets_budget.monthly.id
}

output "budget_name" {
  description = "Name of the monthly cost budget."
  value       = aws_budgets_budget.monthly.name
}

output "anomaly_monitor_arn" {
  description = "ARN of the Cost Explorer anomaly monitor (when enabled)."
  value       = one(aws_ce_anomaly_monitor.service[*].arn)
}

output "cost_allocation_tags" {
  description = "Validated cost-allocation tags (ownership-tracing evidence, C3)."
  value       = merge(var.mandatory_tags, { purpose = "finops-budget" })
}