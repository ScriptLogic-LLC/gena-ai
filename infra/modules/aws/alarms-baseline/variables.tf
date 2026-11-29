variable "expected_account_id" {
  type        = string
  default     = null
  description = "Optional expected AWS account ID; the module refuses to apply against any other account (self-guarding, I1)."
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

variable "alarm_action_arns" {
  type        = list(string)
  description = "SNS topic ARNs that receive alarm notifications."
  validation {
    condition     = length(var.alarm_action_arns) > 0
    error_message = "alarm_action_arns must contain at least one destination."
  }
}

variable "metric_namespace" {
  type        = string
  default     = "AWS/EC2"
  description = "CloudWatch metric namespace."
}

variable "metric_name" {
  type        = string
  default     = "CPUUtilization"
  description = "CloudWatch metric name."
}

variable "statistic" {
  type        = string
  default     = "Average"
  description = "CloudWatch statistic."
}

variable "comparison_operator" {
  type        = string
  default     = "GreaterThanThreshold"
  description = "CloudWatch comparison operator."
}

variable "threshold" {
  type        = number
  default     = 80
  description = "Alarm threshold."
  validation {
    condition     = var.threshold > 0
    error_message = "threshold must be positive."
  }
}

variable "period" {
  type        = number
  default     = 300
  description = "Evaluation period seconds."
  validation {
    condition     = var.period >= 60
    error_message = "period must be at least 60 seconds."
  }
}

variable "evaluation_periods" {
  type        = number
  default     = 2
  description = "Number of evaluation periods."
  validation {
    condition     = var.evaluation_periods >= 1
    error_message = "evaluation_periods must be at least 1."
  }
}

variable "datapoints_to_alarm" {
  type        = number
  default     = 2
  description = "Number of datapoints required to alarm."
  validation {
    condition     = var.datapoints_to_alarm >= 1
    error_message = "datapoints_to_alarm must be at least 1."
  }
}

variable "dimensions" {
  type        = map(string)
  default     = {}
  description = "CloudWatch metric dimensions."
}

variable "treat_missing_data" {
  type        = string
  default     = "missing"
  description = "How to treat missing data (missing, ignore, breaching, notBreaching)."
  validation {
    condition     = contains(["missing", "ignore", "breaching", "notBreaching"], var.treat_missing_data)
    error_message = "treat_missing_data must be missing, ignore, breaching, or notBreaching."
  }
}

variable "enable_ok_actions" {
  type        = bool
  default     = true
  description = "Send notifications when the alarm recovers."
}

variable "enable_insufficient_data_actions" {
  type        = bool
  default     = true
  description = "Send notifications for insufficient data."
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto the alarm."
}
