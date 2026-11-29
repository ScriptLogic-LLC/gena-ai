data "aws_caller_identity" "current" {}

# MFA enforcement (backlog E1 / build.mdc §3.1). The deny-without-MFA SCP is the org-level
# enforcement; the account password policy hardens any remaining static credentials.

resource "aws_organizations_policy" "require_mfa" {
  name        = "${var.org}-${var.env}-require-mfa"
  description = "Deny all actions unless MFA is present (backlog E1)"
  type        = "SERVICE_CONTROL_POLICY"
  content = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "DenyWithoutMFA"
      Effect = "Deny"
      NotAction = [
        "iam:CreateVirtualMFADevice",
        "iam:EnableMFADevice",
        "iam:GetUser",
        "iam:ListMFADevices",
        "iam:ListVirtualMFADevices",
        "iam:ResyncMFADevice",
        "sts:GetSessionToken",
      ]
      Resource = ["*"]
      Condition = {
        BoolIfExists = { "aws:MultiFactorAuthPresent" = "false" }
      }
    }]
  })
}

resource "aws_iam_account_password_policy" "strict" {
  count                          = var.enable_password_policy ? 1 : 0
  minimum_password_length        = var.minimum_password_length
  require_lowercase_characters   = true
  require_numbers                = true
  require_uppercase_characters   = true
  require_symbols                = true
  allow_users_to_change_password = var.allow_users_to_change_password
  max_password_age               = var.max_password_age
  password_reuse_prevention      = var.password_reuse_prevention
}
resource "terraform_data" "guard" {
  input = data.aws_caller_identity.current.account_id

  lifecycle {
    precondition {
      condition     = var.expected_account_id == null || data.aws_caller_identity.current.account_id == var.expected_account_id
      error_message = "Refusing to run against a different AWS account (self-guarding, I1)."
    }
  }
}
