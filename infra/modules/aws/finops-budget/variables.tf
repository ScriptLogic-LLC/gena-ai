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

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto the budget."
}