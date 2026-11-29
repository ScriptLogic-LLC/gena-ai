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
  source = "../../../../modules/aws/identity-oidc"
}

dependency {
  paths = [
    "../permissions-boundary"
  ]
}

inputs = {
  org         = local.common.org
  env         = local.env
  github_org  = get_env("TG_GITHUB_ORG", "acme")
  github_repo = get_env("TG_GITHUB_REPO", "infra")

  # Elevated write role: opt in (module default is read-only, build.mdc §5.1).
  enable_elevated_role = true

  # Attach the hard ceiling from modules/aws/permissions-boundary:
  permissions_boundary_arn = dependency.permissions-boundary.outputs.read_boundary_arn

  # JIT write role is granted only these scoped policies (least privilege §5.1).
  write_policy_arns = []

  mandatory_tags = local.common.mandatory_tags
}