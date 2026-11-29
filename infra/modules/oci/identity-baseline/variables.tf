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

variable "tenancy_ocid" {
  type        = string
  description = "OCI tenancy OCID (the policy boundary root)."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags (§8 mandatory tags)."
}