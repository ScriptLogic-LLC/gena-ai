# Native terraform test fixtures for aws/backup-baseline (G2, build.mdc §3.1).
# Locked (WORM) backup vault + daily plan. mock_provider, plan-only, no credentials.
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

run "vault_is_locked_with_governed_retention_window" {
  command = plan
  assert {
    condition     = aws_backup_vault.this.name == "acme-dev-backup-vault"
    error_message = "Vault name must be <org>-<env>-backup-vault."
  }
  assert {
    condition     = aws_backup_vault_lock_configuration.this.min_retention_days == 7 && aws_backup_vault_lock_configuration.this.max_retention_days == 365
    error_message = "Vault lock must bound retention to 7..365 days by default."
  }
  assert {
    condition     = aws_backup_vault_lock_configuration.this.changeable_for_days == 3
    error_message = "Vault lock must give a 3-day cooling-off window before becoming immutable."
  }
}

run "daily_plan_targets_the_locked_vault" {
  command = plan
  assert {
    condition     = one(aws_backup_plan.this.rule).target_vault_name == "acme-dev-backup-vault"
    error_message = "The backup plan must write to the locked vault."
  }
  assert {
    condition     = one(aws_backup_plan.this.rule).schedule == "cron(0 5 * * ? *)" && one(aws_backup_plan.this.rule).lifecycle[0].delete_after == 30
    error_message = "Defaults: daily 05:00 UTC, deleted after 30 days."
  }
}

run "plan_retention_inside_vault_lock_window_by_default" {
  command = plan
  assert {
    condition     = one(aws_backup_plan.this.rule).lifecycle[0].delete_after >= aws_backup_vault_lock_configuration.this.min_retention_days && one(aws_backup_plan.this.rule).lifecycle[0].delete_after <= aws_backup_vault_lock_configuration.this.max_retention_days
    error_message = "The plan's retention must fall inside the vault lock's min/max window or backups would be rejected."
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
