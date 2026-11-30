# CLEAN control: nothing here may be flagged by any rule.

# Secret-looking names that ARE sensitive.
variable "db_password" {
  type      = string
  sensitive = true
}

variable "client_secret" {
  type        = string
  description = "ok"
  sensitive   = true
}

# Settings ABOUT secrets (bool/number) — these are not secrets. They produced six false
# positives in the real repo (mfa-baseline, repo-guardrails) before the rule excluded them.
variable "enable_password_policy" {
  type    = bool
  default = true
}

variable "max_password_age" {
  type    = number
  default = 90
}

variable "enable_secret_scanning" {
  description = "ok"
  type        = bool
  default     = true
}
