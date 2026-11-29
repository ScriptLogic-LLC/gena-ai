# MFA policy outputs (evidence artifacts, build.mdc §8).

output "policy_id" {
  description = "Require-MFA SCP policy ID (evidence artifact)."
  value       = aws_organizations_policy.require_mfa.id
}