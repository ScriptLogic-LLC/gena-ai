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

variable "monthly_limit" {
  type        = number
  default     = 1000
  description = "Monthly cost budget limit (USD)."
}

variable "alert_threshold_percent" {
  type        = number
  default     = 85
  description = "Forecast threshold (%) that raises a budget alert."
}

variable "alert_sns_topic_arns" {
  type        = list(string)
  default     = []
  description = "SNS topic ARNs for budget/anomaly alerts."
}

variable "alert_email_addresses" {
  type        = list(string)
  default     = []
  description = "Email addresses for budget alerts."
}

variable "account_id" {
  type        = string
  default     = ""
  description = "Governed AWS account ID for the budget scope (empty = calling account)."
}

variable "enable_anomaly_alerts" {
  type        = bool
  default     = true
  description = "Create Cost Explorer anomaly detection for service spend."
}

# Tagging constraints for cost allocation (C3). Tags are the ownership-tracing
# contract; values are validated at the boundary so untagged spend is rejected.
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

variable "allow_unattributed" {
  type        = bool
  default     = false
  description = "Set true only for deliberate exceptions: skip creating aws_budgets_budget and aws_ce_cost_allocation_tag resources (C4 cost-center enforcement guard)."
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto the budget."
}