# Native terraform test fixtures for aws/permissions-boundary (build.mdc §3.1).
# Replaces the dead test/ceiling_test.tf (never executed by terraform test).
# Two ceilings: READ (describe/list/get + SimulatePrincipalPolicy) and ELEVATED
# (read + bounded writes). mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {}

variables {
  org = "acme"
  env = "dev"
  mandatory_tags = {
    owner                 = "platform-engineering"
    "cost-center"         = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "defaults_produce_read_and_elevated_ceilings" {
  command = plan
  assert {
    condition     = output.read_boundary_name == "acme-dev-permissions-boundary-read"
    error_message = "Read boundary must follow the naming convention (drift traceability, build.mdc §8)."
  }
  assert {
    condition     = output.elevated_boundary_name == "acme-dev-permissions-boundary-elevated"
    error_message = "Elevated boundary must follow the naming convention."
  }
}

run "read_ceiling_allows_simulate_policy_and_no_writes" {
  command = plan
  assert {
    condition     = strcontains(aws_iam_policy.read.policy, "iam:SimulatePrincipalPolicy")
    error_message = "Read ceiling must permit iam:SimulatePrincipalPolicy (AWS integration contract)."
  }
  assert {
    condition     = !strcontains(aws_iam_policy.read.policy, "s3:PutBucketPublicAccessBlock")
    error_message = "Read ceiling must not contain the elevated write verbs."
  }
}

run "elevated_ceiling_is_read_superset_plus_writes" {
  command = plan
  assert {
    condition     = strcontains(aws_iam_policy.elevated.policy, "iam:SimulatePrincipalPolicy") && strcontains(aws_iam_policy.elevated.policy, "s3:PutBucketPublicAccessBlock")
    error_message = "Elevated ceiling must be the read ceiling PLUS the bounded write verbs."
  }
}

run "write_verb_in_read_ceiling_rejected" {
  command = plan
  variables {
    boundary_read_actions = ["iam:SimulatePrincipalPolicy", "s3:Get*", "s3:PutObject"]
  }
  expect_failures = [var.boundary_read_actions]
}

run "bare_star_in_read_ceiling_rejected" {
  command = plan
  variables {
    boundary_read_actions = ["*"]
  }
  expect_failures = [var.boundary_read_actions]
}

run "bare_star_in_write_ceiling_rejected" {
  command = plan
  variables {
    boundary_write_actions = ["*"]
  }
  expect_failures = [var.boundary_write_actions]
}

run "iam_wildcard_in_write_ceiling_rejected" {
  command = plan
  variables {
    boundary_write_actions = ["iam:*"]
  }
  expect_failures = [var.boundary_write_actions]
}

run "read_ceiling_without_simulate_policy_rejected" {
  command = plan
  variables {
    boundary_read_actions = ["ec2:Describe*"]
  }
  # Both ceilings must refuse: the read policy requires the self-check verb
  # directly, and the elevated policy inherits it from the read ceiling.
  expect_failures = [aws_iam_policy.read, aws_iam_policy.elevated]
}
