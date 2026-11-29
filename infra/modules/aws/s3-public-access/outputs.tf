# S3 public-access outputs (build.mdc §8).

output "public_access_block_id" {
  description = "Account public-access-block resource ID (evidence artifact)."
  value       = aws_s3_account_public_access_block.this.id
}

output "config_rule_arn" {
  description = "Config rule ARN (evidence artifact)."
  value       = aws_config_config_rule.s3_public_read_prohibited.arn
}