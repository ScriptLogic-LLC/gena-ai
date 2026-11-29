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

variable "subscription_id" {
  type        = string
  description = "Azure subscription ID targeted by the initiative assignment."
  validation {
    condition     = length(var.subscription_id) > 0
    error_message = "subscription_id must not be empty."
  }
}

variable "built_in_display_name" {
  type        = string
  default     = "Azure CIS Microsoft Azure Foundations Benchmark v1.5.0"
  description = "Display name of the CIS initiative."
}

variable "built_in_id" {
  type        = string
  default     = "/providers/Microsoft.Authorization/policySetDefinitions/06a78e20-9358-41c8-8148-3a9eb9052fd2"
  description = "Azure built-in CIS initiative resource ID (Microsoft CIS Foundations Benchmark)."
  validation {
    condition     = length(var.built_in_id) > 0
    error_message = "built_in_id must not be empty."
  }
}

variable "enforce" {
  type        = bool
  default     = true
  description = "Whether assigned policies are enforced (true) or audited only (false)."
}

variable "assignment_name" {
  type        = string
  default     = "cis-baseline"
  description = "Policy assignment name."
}
