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

variable "tenancy_ocid" {
  type        = string
  description = "OCI tenancy OCID (the policy boundary root / target root compartment)."
}

variable "reporting_region" {
  type        = string
  default     = "us-ashburn-1"
  description = "Region Cloud Guard reports findings to (§3.4: use the gov region for OCI GovCloud)."
}

variable "self_manage_resources" {
  type        = bool
  default     = true
  description = "Let Cloud Guard create and manage its own resources (recommended)."
}

variable "detector_recipe_ids" {
  type        = list(string)
  default     = []
  description = "Cloud Guard detector recipe OCIDs to attach to the target."
}

variable "responder_recipe_ids" {
  type        = list(string)
  default     = []
  description = "Cloud Guard responder recipe OCIDs to attach to the target."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags (§8 mandatory tags)."
}