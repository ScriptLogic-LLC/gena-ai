# RDS outputs (evidence artifacts, build.mdc §8).

output "id" {
  description = "RDS instance identifier."
  value       = aws_db_instance.this.id
}

output "arn" {
  description = "RDS instance ARN."
  value       = aws_db_instance.this.arn
}

output "endpoint" {
  description = "RDS instance endpoint."
  value       = aws_db_instance.this.endpoint
}
