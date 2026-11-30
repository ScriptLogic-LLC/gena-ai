# Native terraform test fixtures for aws/identity-oidc — the two-hat split
# (build.mdc §2.2 / §5.1): standing READ hat, opt-in JIT WRITE hat.
# Replaces the dead test/identity_split_test.tf (never executed by terraform test).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {
  # The module builds ARNs from the partition; a random mock string fails ARN
  # validation, so pin a real one.
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  org         = "acme"
  env         = "dev"
  github_org  = "acme"
  github_repo = "infra"
  mandatory_tags = {
    owner                 = "platform-engineering"
    "cost-center"         = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "read_hat_always_present_write_hat_off_by_default" {
  command = plan
  assert {
    condition     = output.read_role_name == "acme-dev-triagero"
    error_message = "Standing read role (triagero) must always exist (build.mdc §5.1)."
  }
  assert {
    condition     = output.write_role_name == null
    error_message = "Write role must NOT exist when enable_elevated_role = false (read-default, build.mdc §2.2)."
  }
  assert {
    condition     = length(aws_iam_role_policy_attachment.write) == 0
    error_message = "No write policy attachments when the elevated role is disabled."
  }
}

run "elevated_opt_in_creates_write_hat" {
  command = plan
  variables {
    enable_elevated_role = true
    write_policy_arns    = ["arn:aws:iam::123456789012:policy/scoped-apply"]
  }
  assert {
    condition     = output.write_role_name == "acme-dev-apply"
    error_message = "enable_elevated_role = true must create the apply role."
  }
  assert {
    condition     = length(aws_iam_role_policy_attachment.write) == 1
    error_message = "One attachment per scoped write policy ARN."
  }
}

run "admin_policy_on_write_hat_rejected" {
  command = plan
  variables {
    enable_elevated_role = true
    write_policy_arns    = ["arn:aws:iam::aws:policy/AdministratorAccess"]
  }
  expect_failures = [var.write_policy_arns]
}

run "poweruser_policy_on_write_hat_rejected" {
  command = plan
  variables {
    enable_elevated_role = true
    write_policy_arns    = ["arn:aws:iam::aws:policy/PowerUserAccess"]
  }
  expect_failures = [var.write_policy_arns]
}

run "glob_read_trust_rejected" {
  command = plan
  variables {
    read_trust_subject_pattern = "*"
  }
  expect_failures = [var.read_trust_subject_pattern]
}

run "glob_write_trust_rejected" {
  command = plan
  variables {
    write_trust_subject_pattern = "ref:refs/heads/*"
  }
  expect_failures = [var.write_trust_subject_pattern]
}

run "default_thumbprints_are_provider_computed" {
  command = plan
  assert {
    condition     = length(var.github_oidc_thumbprints) == 0
    error_message = "Default must be empty: AWS retrieves the thumbprint (no cert pinning)."
  }
}

run "valid_override_thumbprint_accepted" {
  command = plan
  variables {
    github_oidc_thumbprints = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
  }
  assert {
    condition     = length(aws_iam_openid_connect_provider.github.thumbprint_list) == 1
    error_message = "An explicit well-formed thumbprint must be passed through."
  }
}

run "malformed_thumbprint_rejected" {
  command = plan
  variables {
    # 41 chars — the exact shape of the old broken default.
    github_oidc_thumbprints = ["99954df939329375760a317d0f93d06e17a09f214"]
  }
  expect_failures = [var.github_oidc_thumbprints]
}

run "short_thumbprint_rejected" {
  command = plan
  variables {
    # 39 chars — the shape of the old second default.
    github_oidc_thumbprints = ["9c90c79546e4c59b8d05b7f0e3b8b9b9b9b9b9b"]
  }
  expect_failures = [var.github_oidc_thumbprints]
}

run "session_duration_out_of_range_rejected" {
  command = plan
  variables {
    max_session_duration = 100
  }
  expect_failures = [var.max_session_duration]
}
