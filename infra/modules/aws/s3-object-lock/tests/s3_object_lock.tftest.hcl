# Native terraform test fixtures for aws/s3-object-lock (G1, build.mdc §3.1).
# WORM bucket: object lock COMPLIANCE mode, versioning, SSE, public-access block.
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
}

variables {
  org         = "acme"
  env         = "dev"
  bucket_name = "acme-dev-worm-123456789012"
}

run "bucket_is_worm_compliance_mode_with_default_retention" {
  command = plan
  assert {
    condition     = aws_s3_bucket.this.object_lock_enabled && !aws_s3_bucket.this.force_destroy
    error_message = "Bucket must have object lock enabled and must not be force-destroyable."
  }
  assert {
    condition     = one(aws_s3_bucket_object_lock_configuration.this.rule).default_retention[0].mode == "COMPLIANCE"
    error_message = "Retention mode must be COMPLIANCE (GOVERNANCE can be bypassed by admins)."
  }
  assert {
    condition     = one(aws_s3_bucket_object_lock_configuration.this.rule).default_retention[0].days == 365
    error_message = "Default retention must be 365 days."
  }
}

run "versioning_encryption_and_public_block_all_on" {
  command = plan
  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Object lock requires versioning to be Enabled."
  }
  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default[0].sse_algorithm == "AES256"
    error_message = "Bucket must be encrypted at rest."
  }
  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.this.block_public_acls,
      aws_s3_bucket_public_access_block.this.block_public_policy,
      aws_s3_bucket_public_access_block.this.ignore_public_acls,
      aws_s3_bucket_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "All four public-access blocks must be on."
  }
}

run "retention_days_is_configurable" {
  command = plan
  variables {
    retention_days = 2555
  }
  assert {
    condition     = one(aws_s3_bucket_object_lock_configuration.this.rule).default_retention[0].days == 2555
    error_message = "retention_days must flow through to the lock configuration."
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
