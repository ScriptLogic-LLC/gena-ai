include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "github"
  cfg    = local.common.clouds[local.cloud]
  # Control state lives in the org's AWS S3 bucket (metadata, not cloud infra).
  state = local.common.clouds["aws"]
  env   = "dev"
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
    region         = local.state.region
    encrypt        = true
    dynamodb_table = "acme-tfstate-lock"
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "github" {
      owner = "${local.cfg.org}"
      # token is read from the GITHUB_TOKEN environment variable (never committed).
    }
  EOT
}

terraform {
  source = "../../../../modules/github/repo-guardrails"
}

inputs = {
  env          = local.env
  repositories = [for r in split(",", get_env("TG_GITHUB_REPOS", local.cfg.repo)) : trimspace(r)]
}