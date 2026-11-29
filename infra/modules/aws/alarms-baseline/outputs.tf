# AWS alarm outputs (evidence artifacts, build.mdc §8).

output "alarm_id" {
  description = "CloudWatch alarm ID."
  value       = aws_cloudwatch_metric_alarm.cpu.id
}

output "alarm_arn" {
  description = "CloudWatch alarm ARN."
  value       = aws_cloudwatch_metric_alarm.cpu.arn
}
