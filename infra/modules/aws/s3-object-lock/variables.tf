variable "expected_account_id" {
  type        = string
  default     = null
  description = "Optional expected AWS account ID; the module refuses to apply against any other account (self-guarding, I1)."
}

variable "org" {
  type        = string
  description = "Organization short name (naming prefix, build.mdc §8)."
}

variable "env" {
  type        = string
  description = "Environment name (dev|staging|prod)."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod (build.mdc §8)."
  }
}

variable "bucket_name" {
  type        = string
  description = "Globally-unique S3 bucket name for the WORM bucket."
}

variable "retention_days" {
  type        = number
  default     = 365
  description = "Object-lock COMPLIANCE-mode retention period (days)."
}