# Native terraform test fixtures for aws/cloudtrail-org (build.mdc §3.1 / §7.7,
# SOC 2 CC7.2). mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  # aws_iam_policy_document must render valid JSON for the bucket policy.
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}

variables {
  org = "acme"
  env = "prod"
}

run "trail_is_multi_region_org_trail_with_validation" {
  command = plan
  assert {
    condition     = aws_cloudtrail.org.is_multi_region_trail && aws_cloudtrail.org.is_organization_trail
    error_message = "SOC 2 CC7.2: trail must be multi-region AND organization-wide."
  }
  assert {
    condition     = aws_cloudtrail.org.enable_log_file_validation
    error_message = "Log file validation must be enabled (tamper evidence)."
  }
  assert {
    condition     = aws_cloudtrail.org.name == "acme-prod-org-audit"
    error_message = "Trail name must be <org>-<env>-<trail_name> so drift traces back to code (§8)."
  }
}

run "audit_bucket_is_derived_from_account_and_encrypted_with_kms" {
  command = plan
  assert {
    condition     = aws_s3_bucket.audit.bucket == "acme-prod-cloudtrail-123456789012"
    error_message = "Empty bucket_name must derive <org>-<env>-cloudtrail-<account>."
  }
  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.audit.rule).apply_server_side_encryption_by_default[0].sse_algorithm == "aws:kms"
    error_message = "Audit bucket must be KMS-encrypted."
  }
  assert {
    condition     = aws_s3_bucket_versioning.audit.versioning_configuration[0].status == "Enabled"
    error_message = "Audit bucket versioning must be Enabled (immutable logs, §7.7)."
  }
}

run "kms_key_rotates" {
  command = plan
  assert {
    condition     = aws_kms_key.trail.enable_key_rotation
    error_message = "KMS key rotation must be enabled (key hygiene, §7.7)."
  }
}

run "explicit_bucket_name_wins" {
  command = plan
  variables {
    bucket_name = "custom-audit-bucket"
  }
  assert {
    condition     = aws_s3_bucket.audit.bucket == "custom-audit-bucket"
    error_message = "An explicit bucket_name must override the derived name."
  }
}

run "invalid_trail_name_rejected" {
  command = plan
  variables {
    trail_name = "bad_name!"
  }
  expect_failures = [var.trail_name]
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
