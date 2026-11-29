data "aws_caller_identity" "current" {}

# RDS encryption and hardening (backlog E2 / build.mdc §3.1). Storage is encrypted,
# public access is denied, and destructive lifecycle behavior is guarded.

resource "aws_db_instance" "this" {
  identifier              = "${var.org}-${var.env}-rds"
  engine                  = var.engine
  engine_version          = var.engine_version
  instance_class          = var.instance_class
  allocated_storage       = var.allocated_storage
  db_name                 = var.db_name
  username                = var.username
  password                = var.password
  db_subnet_group_name    = var.db_subnet_group_name
  vpc_security_group_ids  = var.vpc_security_group_ids
  multi_az                = var.multi_az
  storage_encrypted       = true
  kms_key_id              = var.kms_key_id
  publicly_accessible     = var.publicly_accessible
  backup_retention_period = var.backup_retention_period
  deletion_protection     = var.deletion_protection
  skip_final_snapshot     = var.skip_final_snapshot
  tags                    = merge(var.mandatory_tags, { purpose = "rds-guardrails" })

  lifecycle {
    precondition {
      condition     = var.publicly_accessible == false
      error_message = "publicly_accessible must remain false (CC6.7)."
    }
    precondition {
      condition     = var.backup_retention_period >= 1
      error_message = "Automated backups must be enabled for RDS recovery."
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
