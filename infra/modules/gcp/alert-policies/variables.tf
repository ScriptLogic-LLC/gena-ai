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
  description = "Environment name (dev|staging|prod)."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod (build.mdc §8)."
  }
}

variable "project_id" {
  type        = string
  description = "GCP project hosting the alert policy."
}

variable "notification_email" {
  type        = string
  description = "Email address for the monitoring notification channel."
  validation {
    condition     = length(var.notification_email) > 0
    error_message = "notification_email must not be empty."
  }
}

variable "metric_type" {
  type        = string
  default     = "compute.googleapis.com/instance/cpu/utilization"
  description = "Google Cloud Monitoring metric type."
}

variable "comparison" {
  type        = string
  default     = "COMPARISON_GT"
  description = "Metric comparison operator."
  validation {
    condition     = contains(["COMPARISON_GT", "COMPARISON_GTE", "COMPARISON_LT", "COMPARISON_LTE", "COMPARISON_EQ", "COMPARISON_NE"], var.comparison)
    error_message = "comparison must be a valid Google Cloud Monitoring comparison enum."
  }
}

variable "threshold_value" {
  type        = number
  default     = 0.8
  description = "Metric threshold."
}

variable "duration" {
  type        = string
  default     = "60s"
  description = "Condition duration."
  validation {
    condition     = length(var.duration) > 0
    error_message = "duration must not be empty."
  }
}

variable "user_labels" {
  type        = map(string)
  default     = {}
  description = "User labels for the alert policy."
}
