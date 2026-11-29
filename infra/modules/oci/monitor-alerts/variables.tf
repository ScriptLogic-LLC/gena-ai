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
  description = "OCI tenancy OCID hosting the alarm."
}

variable "metric_compartment_id" {
  type        = string
  description = "Compartment containing the monitored metric."
}

variable "destination_ocid" {
  type        = string
  description = "Existing OCI notification topic/destination OCID."
}

variable "namespace" {
  type        = string
  default     = "oci_core_cpu"
  description = "OCI monitoring namespace."
}

variable "query" {
  type        = string
  default     = "cpu{resourceType=\"instance\"}.average().rate()"
  description = "OCI monitoring metric query."
  validation {
    condition     = length(var.query) > 0
    error_message = "query must not be empty."
  }
}

variable "resolution" {
  type        = string
  default     = "60s"
  description = "OCI alarm resolution (MQL rule)."
  validation {
    condition     = length(var.resolution) > 0
    error_message = "resolution must not be empty."
  }
}

variable "pending_duration" {
  type        = string
  default     = "PT2M"
  description = "OCI alarm pending duration."
}

variable "severity" {
  type        = string
  default     = "CRITICAL"
  description = "OCI alarm severity."
  validation {
    condition     = contains(["OK", "WARNING", "CRITICAL"], var.severity)
    error_message = "severity must be OK, WARNING, or CRITICAL."
  }
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags."
}
