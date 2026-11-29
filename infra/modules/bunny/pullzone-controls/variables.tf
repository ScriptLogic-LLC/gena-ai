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

variable "origin_url" {
  type        = string
  description = "Origin URL for the pull zone."
}