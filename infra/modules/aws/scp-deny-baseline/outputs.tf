output "policy_id" {
  description = "ID of the SCP (evidence artifact)."
  value       = aws_organizations_policy.deny_baseline.id
}

output "policy_arn" {
  description = "ARN of the SCP."
  value       = aws_organizations_policy.deny_baseline.arn
}

output "policy_document" {
  description = "Rendered SCP JSON (for drift/evidence)."
  value       = local.policy_document
}

output "attached_target_ids" {
  description = "Root/OU IDs the SCP is attached to."
  value       = aws_organizations_policy_attachment.deny_baseline[*].target_id
}