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