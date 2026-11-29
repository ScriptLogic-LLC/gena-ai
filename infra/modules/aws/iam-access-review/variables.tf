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

variable "analyzer_name" {
  type        = string
  default     = "gena-access-review"
  description = "Access Analyzer analyzer name (must be unique within the region)."
  validation {
    condition     = can(regex("^[a-zA-Z0-9-_\\s]+$", var.analyzer_name))
    error_message = "analyzer_name may contain letters, digits, hyphens, underscores, and spaces only."
  }
}

variable "type" {
  type        = string
  default     = "ACCOUNT"
  description = "Access Analyzer type (ACCOUNT only in this module)."
  validation {
    condition     = var.type == "ACCOUNT"
    error_message = "type must be ACCOUNT."
  }
}

variable "iam_user_names" {
  type        = list(string)
  default     = []
  description = "IAM users to document for stale-access removal review (CC6.2)."
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto the analyzer."
}
