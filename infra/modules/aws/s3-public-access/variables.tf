variable "org" {
  type        = string
  description = "Organization short name (naming prefix)."
}

variable "env" {
  type        = string
  description = "Environment name."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod."
  }
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto resources."
}