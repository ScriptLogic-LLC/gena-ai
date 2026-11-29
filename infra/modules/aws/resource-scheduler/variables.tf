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

variable "autoscaling_group_names" {
  type        = list(string)
  default     = []
  description = "Auto Scaling group names to schedule (empty = no-op)."
}

variable "off_recurrence" {
  type        = string
  default     = "0 20 * * 1-5"
  description = "Cron (UTC) to scale down off-hours; default 20:00 weekdays (dave.io '07:00-20:00')."
}

variable "on_recurrence" {
  type        = string
  default     = "0 7 * * 1-5"
  description = "Cron (UTC) to scale back up; default 07:00 weekdays."
}

variable "scale_down_min" {
  type        = number
  default     = 0
  description = "Min size for the off-hours window."
}

variable "scale_down_max" {
  type        = number
  default     = 0
  description = "Max size for the off-hours window."
}

variable "scale_down_desired" {
  type        = number
  default     = 0
  description = "Desired capacity for the off-hours window."
}

variable "scale_up_min" {
  type        = number
  default     = 1
  description = "Min size restored on hours."
}

variable "scale_up_max" {
  type        = number
  default     = 5
  description = "Max size restored on hours."
}

variable "scale_up_desired" {
  type        = number
  default     = 1
  description = "Desired capacity restored on hours."
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags. Informational for this module: aws_autoscaling_schedule supports no tags argument, so these are recorded in the schedule names, not applied to resources."
  # tflint-ignore: terraform_unused_declarations
}