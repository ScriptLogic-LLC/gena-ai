# Resource scheduler outputs — schedule statuses for evidence (build.mdc §8).

output "scale_down_schedules" {
  description = "Off-hours scale-down schedule IDs (evidence artifact)."
  value       = aws_autoscaling_schedule.scale_down[*].id
}

output "scale_up_schedules" {
  description = "On-hours scale-up schedule IDs (evidence artifact)."
  value       = aws_autoscaling_schedule.scale_up[*].id
}

output "autoscaling_group_names" {
  description = "Auto Scaling groups under schedule control."
  value       = var.autoscaling_group_names
}

output "cost_allocation_tags" {
  description = "Validated cost-allocation tags (ownership-tracing evidence, C3)."
  value       = var.mandatory_tags
}