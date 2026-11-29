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

variable "github_org" {
  type        = string
  description = "GitHub organization (OIDC trust subject scoping)."
}

variable "github_repo" {
  type        = string
  description = "GitHub repository (OIDC trust subject scoping)."
}

# Thumbprints: required because the tls_certificate data source hits an external
# URL at plan time, so backendless validation would be nondeterministic and
# would not know which URL or root to use. The two published thumbprints are
# for GitHub's token.actions.githubusercontent.com (OIDC provider audience).
variable "github_oidc_thumbprints" {
  type        = list(string)
  description = "SHA1 thumbprints for GitHub OIDC provider (https://docs.github.com/actions/security-for-github-actions/using-workflow-configuration-with-github-actions/configuring-openid-connect-in-amazon-web-services)."
  default = [
    "99954df939329375760a317d0f93d06e17a09f214",
    "9c90c79546e4c59b8d05b7f0e3b8b9b9b9b9b9b"
  ]
  validation {
    condition     = length(var.github_oidc_thumbprints) > 0
    error_message = "github_oidc_thumbprints must include at least one thumbprint (oidc provider requires thumbprint)."
  }
}

variable "read_trust_subject_pattern" {
  type        = string
  default     = "ref:refs/heads/main"
  description = "Default trust-subject suffix for read role."
  validation {
    condition     = length(var.read_trust_subject_pattern) > 0 && !strcontains(var.read_trust_subject_pattern, "*")
    error_message = "read_trust_subject_pattern must not contain '*': glob trust would let any workflow run read."
  }
}

variable "write_trust_subject_pattern" {
  type        = string
  default     = "ref:refs/heads/main"
  description = "Default trust-subject suffix for write role (repo:org/repo:<pattern>). Must not contain '*': glob trust would let any workflow run write."
  validation {
    condition     = length(var.write_trust_subject_pattern) > 0 && !strcontains(var.write_trust_subject_pattern, "*")
    error_message = "write_trust_subject_pattern must not contain '*': glob trust would let any workflow run write."
  }
}

variable "write_policy_arns" {
  type        = list(string)
  sensitive   = true
  default     = []
  description = "Scoped IAM policy ARNs attached to the JIT write role. BROAD managed policies are rejected — see the attachment precondition (§2.2, §5.1). Sensitive: policy ARNs may reference scoped resources."

  validation {
    condition = alltrue([
      for arn in var.write_policy_arns :
      !can(regex(":(AdministratorAccess|PowerUserAccess|ReadOnlyAccess)$", arn))
    ])
    error_message = "write_policy_arns rejects AdministratorAccess, PowerUserAccess, and ReadOnlyAccess: the write hat must be scoped to the control's resource set, never broad managed policies (§2.2)."
  }
}

variable "enable_elevated_role" {
  type        = bool
  default     = false
  description = "Create the JIT elevated write (apply) role. Off by default: the boundary is read-only until a human opts in (dave.io 'Enable agentic JIT')."
}

variable "permissions_boundary_arn" {
  type        = string
  default     = null
  description = "Optional IAM permissions-boundary ARN (hard ceiling) applied to the read + write roles. When set, BOTH hats inherit the same ceiling — the elevated hat can never exceed what the read hat could see (§2.2, I1)."
}

variable "max_session_duration" {
  type        = number
  default     = 3600
  description = "Maximum session duration (seconds) for the roles."
  validation {
    condition     = var.max_session_duration >= 900 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 900 and 43200 seconds."
  }
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto both roles."
}