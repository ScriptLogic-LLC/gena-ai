variable "org" {
  type        = string
  description = "Organization short name (naming prefix, build.mdc §8)."
}

variable "env" {
  type        = string
  description = "Environment name."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod (build.mdc §8)."
  }
}

variable "trail_name" {
  type        = string
  default     = "org-audit"
  description = "CloudTrail trail-name suffix: <org>-<env>-<trail_name>, so drift traces one-to-one back to code (§8)."
  validation {
    condition     = length(var.trail_name) == 0 || can(regex("^[a-zA-Z0-9][a-zA-Z0-9\\-]*[a-zA-Z0-9]$", var.trail_name))
    error_message = "trail_name must be empty or a valid CloudTrail name (alphanumeric + hyphens)."
  }
}

variable "bucket_name" {
  type        = string
  default     = ""
  description = "S3 bucket for trail logs. Empty derives <org>-<env>-cloudtrail-<account>."
}

variable "kms_deletion_window_in_days" {
  type        = number
  default     = 30
  description = "KMS key deletion window (days)."
}

variable "log_retention_days" {
  type        = number
  default     = 365
  description = "Retention (days) for trail logs (current + noncurrent versions)."
}

variable "enable_key_rotation" {
  type        = bool
  default     = true
  description = "Enable KMS key rotation for the trail encryption key (key hygiene, build.mdc §7.7)."
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto resources."
}