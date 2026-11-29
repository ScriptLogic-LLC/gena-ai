# Permissions-boundary ceilings (build.mdc §3.1 / dave.io AWS integration contract).
# A permissions boundary is an IAM *allowlist* applied as the hard upper bound on a
# role: even a role carrying AdministratorAccess cannot perform an action outside it.
# dave.io requires it to permit `iam:SimulatePrincipalPolicy` so the control identity
# can verify its own effective permissions.
#
# Two ceilings, not one — the module encodes the two-hat split structurally:
#   - boundary read     = what the triagero (plan) hat may EVER do (describe/list/get).
#   - boundary elevated = the read ceiling PLUS the bounded write verbs the
#     approved controls need. Wire read_role <- read, write_role <- elevated
#     through the `identity-oidc` module's `permissions_boundary_arn` input
#     (two attachments, one per hat).

# Partition/account lookups reserved for GovCloud parity in future policy ARNs.
# Today the boundary policies are partition-agnostic (no ARNs embedded), so
# these read as unused to the static check.
# tflint-ignore: terraform_unused_declarations
data "aws_partition" "current" {}
# tflint-ignore: terraform_unused_declarations
data "aws_caller_identity" "current" {}

locals {
  boundary_read_name     = "${var.org}-${var.env}-permissions-boundary-read"
  boundary_elevated_name = "${var.org}-${var.env}-permissions-boundary-elevated"
}

resource "aws_iam_policy" "read" {
  name        = local.boundary_read_name
  description = "READ ceiling for control identities (triagero): describe/list/get only — build.mdc §3.1 / dave.io."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowReadCeiling"
        Effect   = "Allow"
        Action   = var.boundary_read_actions
        Resource = "*"
      }
    ]
  })

  tags = merge(var.mandatory_tags, { purpose = "permissions-boundary-read" })

  lifecycle {
    # dave.io: the boundary MUST permit the agent to self-check its own role.
    precondition {
      condition     = contains(var.boundary_read_actions, "iam:SimulatePrincipalPolicy")
      error_message = "The READ boundary must allow iam:SimulatePrincipalPolicy so the control identity can verify its own effective permissions (dave.io AWS contract)."
    }
    # Fail-closed: a read ceiling that allows writes (or everything) is not a read ceiling.
    precondition {
      condition     = !contains(var.boundary_read_actions, "*")
      error_message = "The READ boundary must not contain a bare '*' action (fail-closed requirement, build.mdc §10)."
    }
  }
}

resource "aws_iam_policy" "elevated" {
  name        = local.boundary_elevated_name
  description = "ELEVATED ceiling (read ceiling + bounded writes) for the JIT apply hat — build.mdc §3.1 / dave.io."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowElevatedCeiling"
        Effect   = "Allow"
        Action   = distinct(concat(var.boundary_read_actions, var.boundary_write_actions))
        Resource = "*"
      }
    ]
  })

  tags = merge(var.mandatory_tags, { purpose = "permissions-boundary-elevated" })

  lifecycle {
    precondition {
      condition     = contains(concat(var.boundary_read_actions, var.boundary_write_actions), "iam:SimulatePrincipalPolicy")
      error_message = "The ELEVATED boundary must inherit iam:SimulatePrincipalPolicy from the read ceiling."
    }
    precondition {
      condition     = !contains(var.boundary_write_actions, "*") && !contains(var.boundary_write_actions, "iam:*")
      error_message = "The ELEVATED boundary must not open '*' or 'iam:*' (fail-closed requirement, build.mdc §10)."
    }
  }
}