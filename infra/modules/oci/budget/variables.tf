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

variable "tenancy_ocid" {
  type        = string
  description = "OCI tenancy OCID (budget compartment / policy boundary root)."
}

variable "monthly_limit" {
  type        = number
  default     = 1000
  description = "Monthly budget limit (tenancy currency)."
}

variable "alert_threshold_percent" {
  type        = number
  default     = 85
  description = "Forecast threshold (%) that raises a budget alert."
  validation {
    condition     = var.alert_threshold_percent > 0 && var.alert_threshold_percent <= 100
    error_message = "alert_threshold_percent must be between 1 and 100."
  }
}

variable "alert_email_addresses" {
  type        = list(string)
  default     = []
  description = "Email recipients for budget alerts (a budget must route at least one)."
}

variable "alert_message" {
  type        = string
  default     = "OCI budget threshold exceeded"
  description = "Alert-rule message body."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags (§8 mandatory tags)."
}