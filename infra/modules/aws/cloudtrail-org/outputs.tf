output "trail_arn" {
  description = "ARN of the organization trail (evidence artifact)."
  value       = aws_cloudtrail.org.arn
}

output "trail_name" {
  description = "Name of the organization trail."
  value       = aws_cloudtrail.org.name
}

output "bucket_name" {
  description = "S3 bucket holding trail logs."
  value       = aws_s3_bucket.audit.id
}

output "kms_key_arn" {
  description = "KMS key ARN encrypting the trail logs."
  value       = aws_kms_key.trail.arn
}