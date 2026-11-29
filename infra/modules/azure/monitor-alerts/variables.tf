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
  description = "Environment name (dev|staging|prod)."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod (build.mdc §8)."
  }
}

variable "resource_group_name" {
  type        = string
  description = "Azure Monitor resource group."
}

variable "target_resource_id" {
  type        = string
  description = "Resource ID targeted by the alert."
}

variable "target_resource_type" {
  type        = string
  default     = "Microsoft.Compute/virtualMachines"
  description = "Resource type targeted by the alert."
}

variable "target_resource_location" {
  type        = string
  default     = "eastus"
  description = "Location of the target resource."
}

variable "metric_name" {
  type        = string
  default     = "Percentage CPU"
  description = "Azure metric name."
}

variable "metric_namespace" {
  type        = string
  default     = "microsoft.compute/virtualmachines"
  description = "Azure metric namespace."
}

variable "metric_dimension_name" {
  type        = string
  default     = "CPU"
  description = "Azure metric dimension name."
}

variable "aggregation" {
  type        = string
  default     = "Average"
  description = "Azure metric aggregation."
  validation {
    condition     = contains(["Average", "Count", "Maximum", "Minimum", "Total"], var.aggregation)
    error_message = "aggregation must be Average, Count, Maximum, Minimum, or Total."
  }
}

variable "operator" {
  type        = string
  default     = "GreaterThan"
  description = "Azure metric alert operator."
  validation {
    condition     = contains(["GreaterThan", "GreaterThanOrEqual", "LessThan", "LessThanOrEqual", "Equal", "NotEqual"], var.operator)
    error_message = "operator must be a valid Azure Monitor metric alert operator."
  }
}

variable "threshold" {
  type        = number
  default     = 80
  description = "Azure metric alert threshold."
  validation {
    condition     = var.threshold > 0
    error_message = "threshold must be positive."
  }
}

variable "window_size" {
  type        = string
  default     = "PT5M"
  description = "Azure metric alert window size (ISO 8601 duration)."
}

variable "frequency" {
  type        = string
  default     = "PT1M"
  description = "Azure metric alert evaluation frequency."
}

variable "severity" {
  type        = number
  default     = 2
  description = "Azure metric alert severity (0-4)."
  validation {
    condition     = var.severity >= 0 && var.severity <= 4
    error_message = "severity must be between 0 and 4."
  }
}

variable "evaluation_frequency" {
  type        = string
  default     = "PT1M"
  description = "Azure metric alert evaluation frequency (retained for interface parity)."
}

variable "notification_email" {
  type        = string
  description = "Email recipient for the action group."
  validation {
    condition     = length(var.notification_email) > 0
    error_message = "notification_email must not be empty."
  }
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto Azure Monitor resources."
}
