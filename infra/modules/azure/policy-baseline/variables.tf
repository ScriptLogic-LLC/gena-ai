variable "expected_subscription_id" {
  type        = string
  default     = null
  description = "Optional expected Azure subscription ID; the module refuses to apply against any other subscription (self-guarding, I1)."
}

variable "org" {
  type        = string
  description = "Organization short name (naming prefix)."
}

variable "env" {
  type        = string
  description = "Environment name (dev|staging|prod)."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod."
  }
}

variable "subscription_id" {
  type        = string
  description = "Subscription to assign the policy to (commercial or government)."
}

variable "management_group_id" {
  type        = string
  default     = ""
  description = "Optional management group to create + assign to (inherits to child subscriptions)."
}