# Contract variable: every control takes org for naming + drift traceability (§8),
# even when the provider API attaches elsewhere. Intentionally unused.
# tflint-ignore: terraform_unused_declarations
variable "expected_project_id" {
  type        = string
  default     = null
  description = "Optional expected GCP project ID; the module refuses to apply against any other project (self-guarding, I1)."
}

variable "org" {
  type        = string
  description = "Organization short name. Informational: GCP org policies attach to org_id, and deny policies carry their own display_name."
}

# Contract variable: every control takes org/env for naming + drift traceability
# (§8), even when the provider API is environment-invariant. Intentionally unused.
# tflint-ignore: terraform_unused_declarations
variable "env" {
  type        = string
  description = "Environment name (dev|staging|prod). Informational: the deny baseline is intentionally environment-invariant."
  # tflint-ignore: terraform_unused_declarations
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod."
  }
}

variable "org_id" {
  type        = string
  description = "GCP organization ID (the policy boundary root)."
}

variable "allowed_member_domains" {
  type        = list(string)
  default     = []
  description = "Allowed identity domains for iam.allowedPolicyMemberDomains (list constraint)."
}

variable "denied_permissions" {
  type = list(string)
  default = [
    "iam.googleapis.com/serviceAccounts.create",
    "iam.googleapis.com/serviceAccountKeys.create",
    "storage.googleapis.com/buckets.delete",
  ]
  description = "IAM permissions denied org-wide (explicit fail-closed layer)."
}

# Reserved for the attachment layer (Org Policy v2 accepts no labels argument).
# tflint-ignore: terraform_unused_declarations
variable "labels" {
  type        = map(string)
  default     = {}
  description = "Labels for future org-policy attachment. Informational today: the Org Policy v2 API (google_org_policy_policy) accepts no labels argument — reserved for the attachment layer."
}