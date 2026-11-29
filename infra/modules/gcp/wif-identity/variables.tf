variable "expected_project_id" {
  type        = string
  default     = null
  description = "Optional expected GCP project ID; the module refuses to apply against any other project (self-guarding, I1)."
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

variable "project_id" {
  type        = string
  description = "GCP project that hosts the identities and receives the role bindings."
}

variable "github_org" {
  type        = string
  description = "GitHub organization trusted by the Workload Identity Federation OIDC provider."
}

variable "github_repo" {
  type        = string
  description = "GitHub repository trusted by the WIF OIDC provider (scoped in the IAM binding)."
}

variable "read_roles" {
  type        = list(string)
  default     = ["roles/viewer"]
  description = "Roles granted to the standing read service account."
}

variable "enable_elevated_service_account" {
  type        = bool
  default     = false
  description = "Create the JIT elevated write service account. Off by default: read-only until a human opts in (§5.1)."
}

variable "elevated_roles" {
  type        = list(string)
  default     = []
  description = "Scoped roles for the opt-in elevated write service account. Broad roles (owner/editor/viewer) are rejected (§5.1)."
  validation {
    condition = alltrue([
      for r in var.elevated_roles :
      !can(regex("(roles/owner|roles/editor|roles/viewer)$", r))
    ])
    error_message = "elevated_roles rejects roles/owner, roles/editor and roles/viewer: keep the write hat scoped (§5.1)."
  }
}