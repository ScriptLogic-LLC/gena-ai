# Native terraform test fixtures for aws/iam-access-review (E4, SOC 2 CC6.2).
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

run "account_scoped_analyzer_by_default" {
  command = plan
  assert {
    condition     = aws_accessanalyzer_analyzer.this.type == "ACCOUNT"
    error_message = "Analyzer must be ACCOUNT-scoped (the only supported type)."
  }
  assert {
    condition     = aws_accessanalyzer_analyzer.this.analyzer_name == "gena-access-review"
    error_message = "Default analyzer name must be gena-access-review."
  }
  assert {
    condition     = length(aws_iam_user.review) == 0
    error_message = "No users are inventoried unless iam_user_names is set."
  }
}

run "users_are_inventoried_one_resource_each" {
  command = plan
  variables {
    iam_user_names = ["alice", "bob"]
  }
  assert {
    condition     = length(aws_iam_user.review) == 2 && contains(keys(aws_iam_user.review), "alice")
    error_message = "Each named IAM user must be inventoried as its own resource (CC6.2 review)."
  }
}

run "duplicate_user_names_collapse" {
  command = plan
  variables {
    iam_user_names = ["alice", "alice"]
  }
  assert {
    condition     = length(aws_iam_user.review) == 1
    error_message = "toset() must de-duplicate user names."
  }
}

run "tags_carry_purpose" {
  command = plan
  variables {
    mandatory_tags = { owner = "platform-engineering" }
  }
  assert {
    condition     = aws_accessanalyzer_analyzer.this.tags["purpose"] == "iam-access-review" && aws_accessanalyzer_analyzer.this.tags["owner"] == "platform-engineering"
    error_message = "Analyzer tags must merge mandatory_tags with purpose=iam-access-review."
  }
}

run "organization_type_rejected" {
  command = plan
  variables {
    type = "ORGANIZATION"
  }
  expect_failures = [var.type]
}

run "bad_analyzer_name_rejected" {
  command = plan
  variables {
    analyzer_name = "bad/name!"
  }
  expect_failures = [var.analyzer_name]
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
