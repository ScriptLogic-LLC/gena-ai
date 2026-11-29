include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "tencent"
  cfg    = local.common.clouds[local.cloud]
  env    = "dev"
}

remote_state {
  backend = "cos" # Tencent Cloud Object Storage state backend
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    region = local.cfg.region
    bucket = get_env("TG_STATE_BUCKET", "acme-tfstate")
    prefix = path_relative_to_include()
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "tencentcloud" {
      region = "${local.cfg.region}"
    }
  EOT
}

terraform {
  source = "../../../../modules/tencentcloud/cam-baseline"
}

inputs = {
  org = local.common.org
  env = local.env
}