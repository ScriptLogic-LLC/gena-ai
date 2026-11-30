# Native terraform test fixtures for aws/s3-public-access (build.mdc §3.1).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {}

variables {
  org = "acme"
  env = "dev"
}

run "all_four_public_access_blocks_on" {
  command = plan
  assert {
    condition = alltrue([
      aws_s3_account_public_access_block.this.block_public_acls,
      aws_s3_account_public_access_block.this.block_public_policy,
      aws_s3_account_public_access_block.this.ignore_public_acls,
      aws_s3_account_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "Fail-closed: all four account-level public access blocks must be true."
  }
}

run "config_rule_uses_aws_managed_public_read_check" {
  command = plan
  assert {
    condition     = one(aws_config_config_rule.s3_public_read_prohibited.source).source_identifier == "S3_BUCKET_PUBLIC_READ_PROHIBITED"
    error_message = "Config rule must use the AWS-managed S3_BUCKET_PUBLIC_READ_PROHIBITED check."
  }
  assert {
    condition     = aws_config_config_rule.s3_public_read_prohibited.name == "acme-dev-s3-public-read-prohibited"
    error_message = "Config rule name must be <org>-<env>-... (drift traceability)."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}

run "empty_org_rejected" {
  command = plan
  variables {
    org = ""
  }
  expect_failures = [var.org]
}
