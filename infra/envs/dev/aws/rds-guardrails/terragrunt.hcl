include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "aws"
  cfg    = local.common.clouds[local.cloud]
  env    = "dev"
}

remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket         = get_env("TG_STATE_BUCKET", "acme-tfstate")
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = local.cfg.region
    encrypt        = true
    dynamodb_table = "acme-tfstate-lock"
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "aws" {
      region = "${local.cfg.region}"
    }
  EOT
}

terraform {
  source = "../../../../modules/aws/rds-guardrails"
}

inputs = {
  org                     = local.common.org
  env                     = local.env
  engine                  = get_env("TG_RDS_ENGINE", "postgres")
  engine_version          = get_env("TG_RDS_ENGINE_VERSION", "15")
  instance_class          = get_env("TG_RDS_INSTANCE_CLASS", "db.t4g.micro")
  allocated_storage       = tonumber(get_env("TG_RDS_ALLOCATED_STORAGE", "20"))
  db_name                 = get_env("TG_RDS_DB_NAME", "app")
  username                = get_env("TG_RDS_USERNAME", "admin")
  password                = get_env("TG_RDS_MASTER_PASSWORD", "")
  db_subnet_group_name    = get_env("TG_RDS_DB_SUBNET_GROUP", "")
  vpc_security_group_ids  = compact(split(",", get_env("TG_RDS_VPC_SECURITY_GROUPS", "")))
  kms_key_id              = get_env("TG_RDS_KMS_KEY_ID", "")
  multi_az                = true
  backup_retention_period = tonumber(get_env("TG_RDS_BACKUP_RETENTION", "7"))
  publicly_accessible     = false
  deletion_protection     = true
  skip_final_snapshot     = false
  mandatory_tags          = local.common.mandatory_tags
}
