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
  description = "Azure subscription ID the read identity scopes to."
}

variable "github_org" {
  type        = string
  description = "GitHub organization trusted by the federated identity credential."
}

variable "github_repo" {
  type        = string
  description = "GitHub repository trusted by the federated identity credential."
}

variable "read_subject_pattern" {
  type        = string
  default     = "ref:refs/heads/main"
  description = "Trust-subject suffix for the standing read identity."
  validation {
    condition     = length(var.read_subject_pattern) > 0 && !strcontains(var.read_subject_pattern, "*")
    error_message = "read_subject_pattern must not contain '*': glob trust would let any workflow run read."
  }
}

variable "write_subject_pattern" {
  type        = string
  default     = "ref:refs/heads/main"
  description = "Trust-subject suffix for the opt-in elevated write identity."
  validation {
    condition     = length(var.write_subject_pattern) > 0 && !strcontains(var.write_subject_pattern, "*")
    error_message = "write_subject_pattern must not contain '*': glob trust would let any workflow run write."
  }
}

variable "enable_elevated" {
  type        = bool
  default     = false
  description = "Create the JIT elevated write app + service principal. Off by default (§5.1)."
}

variable "elevated_role_name" {
  type        = string
  default     = "Contributor"
  description = "Built-in role granted to the elevated write identity. Broad Owner is rejected."
  validation {
    condition     = var.elevated_role_name != "Owner"
    error_message = "elevated_role_name rejects Owner: keep the write hat scoped (§5.1)."
  }
}