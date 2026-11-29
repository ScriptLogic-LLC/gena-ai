# IAM access-review outputs (evidence artifacts, build.mdc §8).

output "analyzer_id" {
  description = "Access Analyzer analyzer ID."
  value       = aws_accessanalyzer_analyzer.this.id
}

output "analyzer_arn" {
  description = "Access Analyzer analyzer ARN."
  value       = aws_accessanalyzer_analyzer.this.arn
}

output "reviewed_user_names" {
  description = "IAM users inventoried for stale-access review."
  value       = [for u in aws_iam_user.review : u.name]
}
