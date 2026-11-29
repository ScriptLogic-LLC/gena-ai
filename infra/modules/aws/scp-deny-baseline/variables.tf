variable "org" {
  type        = string
  description = "Organization short name (naming prefix, build.mdc §8)."
}

variable "env" {
  type        = string
  description = "Environment name."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod (build.mdc §8)."
  }
}

variable "policy_name" {
  type        = string
  default     = "scp-deny-iam"
  description = "SCP name suffix — matches the module so drift traces one-to-one back to code (§8)."
}

variable "deny_actions" {
  type        = list(string)
  description = "IAM/service actions to explicitly deny (fail-closed guardrails, build.mdc §3.1)."
  default = [
    "iam:*",
    "organizations:LeaveOrganization",
    "organizations:DeleteOrganization",
    "organizations:RemoveAccountFromOrganization",
    "kms:ScheduleKeyDeletion",
    "kms:DisableKey",
    "cloudtrail:StopLogging",
    "cloudtrail:DeleteTrail",
    "config:DeleteConfigurationRecorder",
    "logs:DeleteLogGroup",
    "s3:DeleteBucket",
    "sts:*",
  ]
}

variable "target_ids" {
  type        = list(string)
  default     = []
  description = "AWS Organizations root/OU IDs to attach the SCP to (empty = create only, attach later)."
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto the policy (owner/cost-center/data-classification/compliance)."
}