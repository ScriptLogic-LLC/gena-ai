# Identity outputs — OIDC provider + read/write roles (build.mdc §8).

output "oidc_provider_arn" {
  description = "OIDC provider ARN (evidence artifact)."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "read_role_arn" {
  description = "Standing read-only (triagero) role ARN (evidence artifact)."
  value       = aws_iam_role.read.arn
}

output "write_role_arn" {
  description = "JIT elevated write (apply) role ARN — only exists when enable_elevated_role = true (evidence artifact)."
  value       = one(aws_iam_role.write[*].arn)
}

output "read_role_name" {
  description = "Name of the read-only role."
  value       = aws_iam_role.read.name
}

output "write_role_name" {
  description = "Name of the elevated write role (empty unless enabled)."
  value       = one(aws_iam_role.write[*].name)
}