variable "expected_project_id" {
  type        = string
  default     = null
  description = "Optional expected GCP project ID; the module refuses to apply against any other project (self-guarding, I1)."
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

variable "billing_account" {
  type        = string
  description = "GCP billing account ID the budget applies to."
}

variable "monthly_limit" {
  type        = number
  default     = 1000
  description = "Monthly budget limit (currency units, see currency_code)."
}

variable "currency_code" {
  type        = string
  default     = "USD"
  description = "ISO 4217 currency code for the budget."
}

variable "alert_threshold_percent" {
  type        = number
  default     = 80
  description = "Forecast threshold (%) that raises a budget alert."
}

# Tagging constraints for cost allocation (C3). GCP billing budgets do not
# support resource-level labels, so the ownership contract is enforced at
# the module boundary and exposed as validated evidence output.
variable "required_tags" {
  type        = list(string)
  default     = ["owner", "cost-center", "data-classification", "compliance"]
  description = "Tag/label keys that must be present in mandatory_labels (same four keys as root.hcl)."
  validation {
    condition = alltrue([
      for k in var.required_tags :
      contains(["owner", "cost-center", "data-classification", "compliance"], k)
    ])
    error_message = "required_tags may only contain owner, cost-center, data-classification, and compliance."
  }
}

variable "mandatory_labels" {
  type        = map(string)
  default     = {}
  description = "Cost-allocation labels recorded as ownership evidence for the budget."
}

variable "allow_unattributed" {
  type        = bool
  default     = false
  description = "Set true only for deliberate exceptions: skip creating google_billing_budget (C4 cost-center enforcement guard)."
}