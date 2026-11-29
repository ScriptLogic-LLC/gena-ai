include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Sovereign partition: AWS GovCloud (US) — build.mdc §3.2.
locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "aws-gov"
  cfg    = local.common.clouds[local.cloud]
  env    = "prod"
}

remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket         = get_env("TG_STATE_BUCKET", "acme-tfstate-gov")
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = local.cfg.region
    encrypt        = true
    dynamodb_table = "acme-tfstate-lock-gov"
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
  source = "../../../../modules/aws/scp-deny-baseline"
}

inputs = {
  org            = local.common.org
  env            = local.env
  mandatory_tags = merge(local.common.mandatory_tags, { "data-classification" = "restricted", "cmu" = "yes" })
  target_ids     = []
}