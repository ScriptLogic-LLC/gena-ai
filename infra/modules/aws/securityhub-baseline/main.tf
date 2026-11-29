data "aws_caller_identity" "current" {}

# Threat-detection coverage (backlog D1 / build.mdc §3.1). GuardDuty + Security Hub are
# the always-on detective layer that feeds findings back to code.

resource "aws_guardduty_detector" "this" {
  enable                       = true
  finding_publishing_frequency = "FIFTEEN_MINUTES"
}

resource "aws_securityhub_account" "this" {
  auto_enable_controls = true
}

resource "aws_securityhub_standards_subscription" "cis" {
  count         = var.cis_standards_arn != null ? 1 : 0
  standards_arn = var.cis_standards_arn
  depends_on    = [aws_securityhub_account.this]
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
