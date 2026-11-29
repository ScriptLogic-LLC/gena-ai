data "aws_caller_identity" "current" {}

# Backup with vault lock (backlog G2 / build.mdc §3.1). A locked (WORM) backup vault plus
# a daily backup plan; retention is immutable once the vault lock is applied.

resource "aws_backup_vault" "this" {
  name = "${var.org}-${var.env}-backup-vault"
}

resource "aws_backup_vault_lock_configuration" "this" {
  backup_vault_name   = aws_backup_vault.this.name
  changeable_for_days = var.changeable_for_days
  max_retention_days  = var.max_retention_days
  min_retention_days  = var.min_retention_days
}

resource "aws_backup_plan" "this" {
  name = "${var.org}-${var.env}-daily"

  rule {
    rule_name         = "daily"
    target_vault_name = aws_backup_vault.this.name
    schedule          = var.schedule

    lifecycle {
      delete_after = var.retention_days
    }
  }
}
resource "terraform_data" "guard" {
  input = data.aws_caller_identity.current.account_id

  lifecycle {
    precondition {
      condition     = var.expected_account_id == null || data.aws_caller_identity.current.account_id == var.expected_account_id
      error_message = "Refusing to run against a different AWS account (self-guarding, I1)."
    }
  }
}
