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

variable "enable_password_policy" {
  type        = bool
  default     = true
  description = "Apply the strict IAM account password policy."
}

variable "minimum_password_length" {
  type        = number
  default     = 14
  description = "Minimum password length."
}

variable "allow_users_to_change_password" {
  type        = bool
  default     = false
  description = "Allow IAM users to change their own password."
}

variable "max_password_age" {
  type        = number
  default     = 90
  description = "Maximum password age (days)."
}

variable "password_reuse_prevention" {
  type        = number
  default     = 24
  description = "Number of previous passwords disallowed for reuse."
}