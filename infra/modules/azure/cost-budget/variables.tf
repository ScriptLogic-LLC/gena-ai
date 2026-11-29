variable "expected_subscription_id" {
  type        = string
  default     = null
  description = "Optional expected Azure subscription ID; the module refuses to apply against any other subscription (self-guarding, I1)."
}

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

variable "subscription_id" {
  type        = string
  description = "Azure subscription ID the budget applies to."
}

variable "monthly_limit" {
  type        = number
  default     = 1000
  description = "Monthly budget limit (currency units)."
}

variable "budget_start_date" {
  type        = string
  default     = "2026-12-01T00:00:00Z"
  description = "Budget time-period start (RFC3339)."
}

variable "budget_end_date" {
  type        = string
  default     = "2027-12-01T00:00:00Z"
  description = "Budget time-period end (RFC3339)."
}

variable "alert_threshold_percent" {
  type        = number
  default     = 85
  description = "Forecast threshold (%) that raises a budget alert."
}

variable "alert_email_addresses" {
  type        = list(string)
  sensitive   = true
  default     = []
  description = "Email addresses for budget alerts (PII — mark sensitive, replace placeholder)."
}