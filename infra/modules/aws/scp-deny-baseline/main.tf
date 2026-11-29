locals {
  policy_name = "${var.org}-${var.env}-${var.policy_name}"

  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyDangerousActions"
        Effect   = "Deny"
        Action   = var.deny_actions
        Resource = "*"
      }
    ]
  })
}

resource "aws_organizations_policy" "deny_baseline" {
  name        = local.policy_name
  description = "Deny-by-default SCP baseline (build.mdc §3.1); scope: ${join(", ", var.deny_actions)}"
  type        = "SERVICE_CONTROL_POLICY"
  content     = local.policy_document
  tags        = merge(var.mandatory_tags, { purpose = var.policy_name })

  lifecycle {
    precondition {
      condition     = length(var.deny_actions) > 0
      error_message = "A deny baseline must deny at least one action (fail-closed requirement, build.mdc §5.1)."
    }
    precondition {
      condition     = !strcontains(local.policy_document, "FullAWSAccess")
      error_message = "The SCP must not re-grant FullAWSAccess (anti-pattern, build.mdc §10)."
    }
    postcondition {
      condition     = !strcontains(local.policy_document, "FullAWSAccess")
      error_message = "Applied SCP must not contain FullAWSAccess (runtime guard, build.mdc §10)."
    }
  }
}

resource "aws_organizations_policy_attachment" "deny_baseline" {
  count     = length(var.target_ids)
  policy_id = aws_organizations_policy.deny_baseline.id
  target_id = var.target_ids[count.index]
}