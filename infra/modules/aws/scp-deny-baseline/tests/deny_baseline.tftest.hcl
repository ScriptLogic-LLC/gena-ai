# Native terraform test fixtures for aws/scp-deny-baseline (build.mdc §3.1 / §10).
# Replaces the dead test/deny_baseline_test.tf, which `terraform test` never ran
# (invalid `source = ".."` + non-existent `test` block => 0 tests executed).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {}

variables {
  org = "acme"
  env = "prod"
  mandatory_tags = {
    owner                 = "platform-engineering"
    "cost-center"         = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "default_baseline_denies_iam_and_sts" {
  command = plan
  assert {
    condition     = strcontains(output.policy_document, "iam:*") && strcontains(output.policy_document, "sts:*")
    error_message = "Default deny baseline must deny iam:* and sts:* (fail-closed, build.mdc §3.1)."
  }
  assert {
    condition     = !strcontains(output.policy_document, "FullAWSAccess")
    error_message = "SCP must not re-grant FullAWSAccess (anti-pattern, build.mdc §10)."
  }
  assert {
    condition     = strcontains(output.policy_document, "\"Effect\":\"Deny\"")
    error_message = "Baseline statement must be an explicit Deny."
  }
}

run "empty_deny_actions_rejected" {
  command = plan
  variables {
    deny_actions = []
  }
  expect_failures = [aws_organizations_policy.deny_baseline]
}

run "full_access_in_deny_rejected" {
  command = plan
  variables {
    deny_actions = ["FullAWSAccess"]
  }
  expect_failures = [aws_organizations_policy.deny_baseline]
}

run "attaches_to_every_target" {
  command = plan
  variables {
    target_ids = ["r-abcd1234", "ou-abcd-12345678"]
  }
  assert {
    condition     = length(aws_organizations_policy_attachment.deny_baseline) == 2
    error_message = "One attachment per target_id."
  }
}

run "no_targets_creates_policy_only" {
  command = plan
  variables {
    target_ids = []
  }
  assert {
    condition     = length(aws_organizations_policy_attachment.deny_baseline) == 0
    error_message = "Empty target_ids must create the SCP without attaching it."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
