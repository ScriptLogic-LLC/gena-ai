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
  source = "../../../../modules/aws/s3-public-access"
}

inputs = {
  org            = local.common.org
  env            = local.env
  mandatory_tags = local.common.mandatory_tags
}

# Ordering only (no outputs are read), so the plural `dependencies` block is the valid form.
# The previous `dependency { paths = [...] }` is a Terragrunt parse error.
dependencies {
  paths = ["../scp-baseline"]
}