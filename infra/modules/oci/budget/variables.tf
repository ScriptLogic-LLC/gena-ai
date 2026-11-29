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

variable "required_tags" {
  type        = list(string)
  default     = ["owner", "cost-center", "data-classification", "compliance"]
  description = "Tag keys that must be present in freeform_tags (same four keys as root.hcl)."
  validation {
    condition = alltrue([
      for k in var.required_tags :
      contains(["owner", "cost-center", "data-classification", "compliance"], k)
    ])
    error_message = "required_tags may only contain owner, cost-center, data-classification, and compliance."
  }
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags (§8 mandatory tags)."
}

variable "allow_unattributed" {
  type        = bool
  default     = false
  description = "Set true only for deliberate exceptions: skip creating oci_budget_budget (C4 cost-center enforcement guard)."
}
