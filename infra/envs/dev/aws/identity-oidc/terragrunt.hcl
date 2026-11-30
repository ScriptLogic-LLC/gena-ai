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

# Terragrunt requires a LABELLED dependency block with `config_path`; the previous unlabelled
# `dependency { paths = [...] }` is a parse error ("All dependency blocks must have 1 labels"),
# which broke `terragrunt run-all` for the whole tree. The label is what `inputs` reads below.
dependency "permissions-boundary" {
  config_path = "../permissions-boundary"

  # A fresh checkout has no applied outputs. Mocks are allowed ONLY for init/validate so that
  # `run-all validate` works. They are deliberately NOT allowed for plan or apply: a mocked ARN
  # in a saved plan would be applied. Plan/apply need permissions-boundary applied first.
  mock_outputs = {
    read_boundary_arn = "arn:aws:iam::123456789012:policy/mock-permissions-boundary-read"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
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