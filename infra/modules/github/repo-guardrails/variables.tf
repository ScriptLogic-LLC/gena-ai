variable "env" {
  type        = string
  description = "Environment name (dev|staging|prod) — scope label for evidence naming."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod."
  }
}

variable "repositories" {
  type        = list(string)
  description = "Repository names (owner is set at provider level) to enforce guardrails on."
}

variable "default_branch" {
  type        = string
  default     = "main"
  description = "Protected branch name."
}

variable "visibility" {
  type        = string
  default     = "private"
  description = "Repository visibility (private|internal|public)."
}

variable "required_approving_review_count" {
  type        = number
  default     = 1
  description = "Number of required approving reviewers before merge."
}

variable "require_code_owner_reviews" {
  type        = bool
  default     = true
  description = "Require a review from a CODEOWNERS owner."
}

variable "enable_dependabot" {
  type        = bool
  default     = true
  description = "Enable Dependabot vulnerability alerts."
}

variable "enable_advanced_security" {
  type        = bool
  default     = false
  description = "Enable GitHub Advanced Security (license-gated on most plans)."
}

variable "enable_secret_scanning" {
  type        = bool
  default     = true
  description = "Enable secret scanning."
}

variable "enable_push_protection" {
  type        = bool
  default     = true
  description = "Enable secret-scanning push protection."
}