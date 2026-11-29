# Backup outputs (evidence artifacts, build.mdc §8).

output "vault_id" {
  description = "Backup vault name."
  value       = aws_backup_vault.this.id
}

output "vault_arn" {
  description = "Backup vault ARN."
  value       = aws_backup_vault.this.arn
}

output "plan_id" {
  description = "Backup plan ID."
  value       = aws_backup_plan.this.id
}