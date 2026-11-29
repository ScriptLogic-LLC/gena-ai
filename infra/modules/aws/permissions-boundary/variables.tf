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

variable "boundary_read_actions" {
  type        = list(string)
  description = "Hard ceiling for the READ hat (triagero): describe/list/get verbs only, plus iam:SimulatePrincipalPolicy for the self-check. The ceiling may never contain write verbs — that is what makes it a read ceiling."
  default = [
    "ec2:Describe*",
    "ec2:Get*",
    "autoscaling:Describe*",
    "s3:Get*",
    "s3:List*",
    "iam:Get*",
    "iam:List*",
    "iam:SimulatePrincipalPolicy",
    "cloudtrail:DescribeTrails",
    "cloudtrail:GetTrailStatus",
    "cloudtrail:GetEventSelectors",
    "config:Describe*",
    "config:Get*",
    "organizations:DescribeOrganization",
    "organizations:List*",
    "sts:GetCallerIdentity",
    "budgets:ViewBudget",
    "ce:Get*",
  ]

  validation {
    condition = alltrue([
      for a in var.boundary_read_actions :
      !can(regex(":(Put|Post|Create|Update|Delete|Attach|Detach|Remove|Start|Stop|Reboot|Run|Apply|Modify|Tag|Untag|Enable|Disable).*", a)) && (a != "*")
    ])
    error_message = "boundary_read_actions is a READ ceiling: no write verbs (Put*/Create*/Delete*/Modify*/…) and no bare '*'. Writes belong in boundary_write_actions only."
  }
}

variable "boundary_write_actions" {
  type        = list(string)
  description = "Bounded extra ceiling granted ONLY to the elevated write hat — write verbs the approved controls need, nothing more (fail-closed default: deny)."
  default = [
    "s3:PutBucketPublicAccessBlock",
  ]

  validation {
    condition = alltrue([
      for a in var.boundary_write_actions :
      (a != "*") && (a != "iam:*")
    ])
    error_message = "boundary_write_actions must name bounded write verbs (e.g. s3:PutBucketPublicAccessBlock) — never '*' or 'iam:*'."
  }
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto the boundary policy (owner/cost-center/data-classification/compliance)."
}