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

variable "changeable_for_days" {
  type        = number
  default     = 3
  description = "Days the vault lock remains changeable before locking."
}

variable "max_retention_days" {
  type        = number
  default     = 365
  description = "Maximum backup retention (days)."
}

variable "min_retention_days" {
  type        = number
  default     = 7
  description = "Minimum backup retention (days)."
}

variable "schedule" {
  type        = string
  default     = "cron(0 5 * * ? *)"
  description = "AWS Backup plan schedule expression."
}

variable "retention_days" {
  type        = number
  default     = 30
  description = "Backup plan lifecycle delete-after (days)."
}