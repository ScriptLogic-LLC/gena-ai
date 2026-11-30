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
  description = "Azure subscription ID the budget applies to. Accepts a bare UUID or the full /subscriptions/<uuid> resource ID; the module normalizes it for azurerm_consumption_budget_subscription."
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

variable "required_tags" {
  type        = list(string)
  default     = ["owner", "cost-center", "data-classification", "compliance"]
  description = "Tag keys that must be present in mandatory_tags (same four keys as root.hcl)."
  validation {
    condition = alltrue([
      for k in var.required_tags :
      contains(["owner", "cost-center", "data-classification", "compliance"], k)
    ])
    error_message = "required_tags may only contain owner, cost-center, data-classification, and compliance."
  }
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Cost-allocation tags (ownership-tracing evidence, C3). Must include every required_tags key."
}

variable "allow_unattributed" {
  type        = bool
  default     = false
  description = "Set true only for deliberate exceptions: skip creating azurerm_consumption_budget_subscription (C4 cost-center enforcement guard)."
}