# Native terraform test fixtures for aws/rds-guardrails (E2, SOC 2 CC6.7).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
}

variables {
  org                    = "acme"
  env                    = "dev"
  engine                 = "postgres"
  engine_version         = "15"
  instance_class         = "db.t4g.micro"
  allocated_storage      = 20
  db_name                = "app"
  username               = "admin"
  password               = "a-long-enough-pass"
  db_subnet_group_name   = "default"
  vpc_security_group_ids = ["sg-0123456789abcdef0"]
}

run "secure_defaults" {
  command = plan
  assert {
    condition     = aws_db_instance.this.storage_encrypted
    error_message = "CC6.7: storage must always be encrypted at rest."
  }
  assert {
    condition     = !aws_db_instance.this.publicly_accessible
    error_message = "CC6.7: instance must not be publicly accessible."
  }
  assert {
    condition     = aws_db_instance.this.deletion_protection && aws_db_instance.this.multi_az
    error_message = "Deletion protection and multi-AZ must default on."
  }
  assert {
    condition     = !aws_db_instance.this.skip_final_snapshot && aws_db_instance.this.backup_retention_period == 7
    error_message = "Final snapshot on delete and 7-day backups must be the defaults."
  }
  assert {
    condition     = aws_db_instance.this.identifier == "acme-dev-rds"
    error_message = "Identifier must be <org>-<env>-rds (drift traceability)."
  }
}

run "public_access_rejected" {
  command = plan
  variables {
    publicly_accessible = true
  }
  expect_failures = [var.publicly_accessible]
}

run "short_password_rejected" {
  command = plan
  variables {
    password = "bad"
  }
  expect_failures = [var.password]
}

run "storage_below_minimum_rejected" {
  command = plan
  variables {
    allocated_storage = 1
  }
  expect_failures = [var.allocated_storage]
}

run "backup_retention_overflow_rejected" {
  command = plan
  variables {
    backup_retention_period = 99
  }
  expect_failures = [var.backup_retention_period]
}

run "backups_disabled_rejected" {
  command = plan
  variables {
    backup_retention_period = 0
  }
  expect_failures = [aws_db_instance.this]
}

run "unknown_engine_rejected" {
  command = plan
  variables {
    engine = "notadb"
  }
  expect_failures = [var.engine]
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
    error_message = "Guard must pass when the caller account matches expected_account_id."
  }
}
