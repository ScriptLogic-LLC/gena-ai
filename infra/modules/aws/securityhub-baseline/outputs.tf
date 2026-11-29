# Threat-detection outputs (evidence artifacts, build.mdc §8).

output "guardduty_detector_id" {
  description = "GuardDuty detector ID."
  value       = aws_guardduty_detector.this.id
}

output "securityhub_account_id" {
  description = "Security Hub account ID."
  value       = aws_securityhub_account.this.id
}