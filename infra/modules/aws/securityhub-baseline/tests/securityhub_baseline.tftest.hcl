# Native terraform test fixtures for aws/securityhub-baseline (D1, build.mdc §3.1).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
}

variables {
  org = "acme"
  env = "dev"
}

run "guardduty_and_securityhub_always_on" {
  command = plan
  assert {
    condition     = aws_guardduty_detector.this.enable && aws_guardduty_detector.this.finding_publishing_frequency == "FIFTEEN_MINUTES"
    error_message = "GuardDuty must be enabled and publish findings every 15 minutes."
  }
  assert {
    condition     = aws_securityhub_account.this.auto_enable_controls
    error_message = "Security Hub must auto-enable new controls."
  }
}

run "no_cis_subscription_unless_arn_supplied" {
  command = plan
  assert {
    condition     = length(aws_securityhub_standards_subscription.cis) == 0
    error_message = "CIS standards subscription is opt-in via cis_standards_arn."
  }
}

run "cis_subscription_created_when_arn_supplied" {
  command = plan
  variables {
    cis_standards_arn = "arn:aws:securityhub:us-east-1::standards/cis-aws-foundations-benchmark/v/1.4.0"
  }
  assert {
    condition     = length(aws_securityhub_standards_subscription.cis) == 1
    error_message = "Supplying cis_standards_arn must subscribe to that standard."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}

run "self_guard_rejects_wrong_account" {
  command = plan
  variables {
    expected_account_id = "999999999999"
  }
  expect_failures = [terraform_data.guard]
}

run "self_guard_accepts_matching_account" {
  command = plan
  variables {
    expected_account_id = "123456789012"
  }
  assert {
    condition     = terraform_data.guard.input == "123456789012"
    error_message = "Guard must pass when the caller account matches."
  }
}
