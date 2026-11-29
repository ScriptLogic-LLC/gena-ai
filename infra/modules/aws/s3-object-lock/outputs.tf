# WORM bucket outputs (evidence artifacts, build.mdc §8).

output "bucket_id" {
  description = "WORM S3 bucket name."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "WORM S3 bucket ARN."
  value       = aws_s3_bucket.this.arn
}