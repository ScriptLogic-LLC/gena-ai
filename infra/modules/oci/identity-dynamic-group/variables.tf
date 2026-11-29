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
  description = "OCI tenancy OCID (the policy boundary root)."
}

variable "read_matching_rule" {
  type        = string
  description = "Dynamic-group matching rule for the standing read identity (OCI matching-rule syntax). Members are instances/principals — no static keys (§5.1)."
  validation {
    condition     = length(var.read_matching_rule) > 0
    error_message = "read_matching_rule must not be empty."
  }
}

variable "read_statements_extra" {
  type        = list(string)
  default     = []
  description = "Extra least-privilege 'allow' statements appended to the read policy baseline (the baseline always permits read all-resources in tenancy)."
}

variable "write_matching_rule" {
  type        = string
  default     = null
  description = "Dynamic-group matching rule for the opt-in elevated write identity (only used when enable_elevated_group is true)."
}

variable "write_policy_statements" {
  type        = list(string)
  default     = []
  sensitive   = true
  description = "Scoped 'allow … where …' statements for the JIT write policy. A broad 'manage all-resources in tenancy' statement is rejected (§2.2)."
  validation {
    condition = alltrue([
      for s in var.write_policy_statements :
      !strcontains(s, "manage all-resources in tenancy")
    ])
    error_message = "write_policy_statements rejects 'manage all-resources in tenancy': keep the write hat scoped (§2.2 / §5.1)."
  }
}

variable "enable_elevated_group" {
  type        = bool
  default     = false
  description = "Create the JIT elevated write dynamic group + policy. Off by default: the boundary is read-only until a human opts in (§5.1)."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags (§8 mandatory tags)."
}