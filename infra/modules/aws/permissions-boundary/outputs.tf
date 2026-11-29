output "read_boundary_arn" {
  description = "ARN of the READ ceiling (attach to the triagero role)."
  value       = aws_iam_policy.read.arn
}

output "elevated_boundary_arn" {
  description = "ARN of the ELEVATED ceiling (attach to the JIT apply role). Strict superset of the read ceiling plus the bounded write verbs."
  value       = aws_iam_policy.elevated.arn
}

output "read_boundary_name" {
  description = "Name of the READ ceiling policy."
  value       = aws_iam_policy.read.name
}

output "elevated_boundary_name" {
  description = "Name of the ELEVATED ceiling policy."
  value       = aws_iam_policy.elevated.name
}

output "read_boundary_id" {
  description = "ID of the READ ceiling policy (evidence artifact)."
  value       = aws_iam_policy.read.id
}

output "elevated_boundary_id" {
  description = "ID of the ELEVATED ceiling policy (evidence artifact)."
  value       = aws_iam_policy.elevated.id
}