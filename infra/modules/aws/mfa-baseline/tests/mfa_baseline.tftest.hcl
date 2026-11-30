# Native terraform test fixtures for aws/mfa-baseline (E1, SOC 2 CC6.1).
# Deny-without-MFA SCP + strict account password policy.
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

run "scp_denies_everything_without_mfa_except_enrolment" {
  command = plan
  assert {
    condition     = aws_organizations_policy.require_mfa.type == "SERVICE_CONTROL_POLICY"
    error_message = "Must be a service control policy."
  }
  assert {
    condition     = jsondecode(aws_organizations_policy.require_mfa.content).Statement[0].Effect == "Deny"
    error_message = "Statement must be an explicit Deny."
  }
  assert {
    condition     = jsondecode(aws_organizations_policy.require_mfa.content).Statement[0].Condition.BoolIfExists["aws:MultiFactorAuthPresent"] == "false"
    error_message = "Deny must trigger when MFA is absent (BoolIfExists catches missing keys too)."
  }
  assert {
    condition     = contains(jsondecode(aws_organizations_policy.require_mfa.content).Statement[0].NotAction, "iam:EnableMFADevice")
    error_message = "MFA enrolment must stay allowed or users can never become compliant."
  }
}

run "scp_name_follows_convention" {
  command = plan
  assert {
    condition     = aws_organizations_policy.require_mfa.name == "acme-dev-require-mfa"
    error_message = "Policy name must be <org>-<env>-require-mfa (drift traceability)."
  }
}

run "strict_password_policy_by_default" {
  command = plan
  assert {
    condition     = aws_iam_account_password_policy.strict[0].minimum_password_length == 14 && aws_iam_account_password_policy.strict[0].max_password_age == 90 && aws_iam_account_password_policy.strict[0].password_reuse_prevention == 24
    error_message = "Defaults: 14 chars, 90-day max age, 24-password reuse prevention."
  }
  assert {
    condition = alltrue([
      aws_iam_account_password_policy.strict[0].require_lowercase_characters,
      aws_iam_account_password_policy.strict[0].require_uppercase_characters,
      aws_iam_account_password_policy.strict[0].require_numbers,
      aws_iam_account_password_policy.strict[0].require_symbols,
    ])
    error_message = "Password policy must require all four character classes."
  }
  assert {
    condition     = !aws_iam_account_password_policy.strict[0].allow_users_to_change_password
    error_message = "Users must not be able to change their own password by default."
  }
}

run "password_policy_can_be_disabled" {
  command = plan
  variables {
    enable_password_policy = false
  }
  assert {
    condition     = length(aws_iam_account_password_policy.strict) == 0
    error_message = "enable_password_policy = false must skip the password policy (SCP stays)."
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
