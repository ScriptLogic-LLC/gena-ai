include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Boundary bootstrap for one AWS account (build.mdc §4 accounts/).
locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "aws"
  cfg    = local.common.clouds[local.cloud]
}

remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket         = get_env("TG_STATE_BUCKET", "acme-tfstate")
    key            = "accounts/${local.cfg.account_id}/terraform.tfstate"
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
  # Account-level identity bootstrap (read triagero + JIT write apply roles).
  source = "../../../modules/aws/identity-oidc"
}

inputs = {
  org                  = local.common.org
  env                  = "prod"
  github_org           = get_env("TG_GITHUB_ORG", "acme")
  github_repo          = get_env("TG_GITHUB_REPO", "infra")
  enable_elevated_role = true
  # permissions_boundary_arn = "<boundary ARN from modules/aws/permissions-boundary>"
  write_policy_arns = []
  mandatory_tags    = local.common.mandatory_tags
}

# Ordering only (no outputs are read here; the boundary ARN input is still commented out), so the
# plural `dependencies` block is the valid form. The previous `dependency { paths = [...] }` is a
# Terragrunt parse error that broke `terragrunt run-all` for the whole tree.
dependencies {
  paths = ["../../../envs/dev/aws/permissions-boundary"]
}