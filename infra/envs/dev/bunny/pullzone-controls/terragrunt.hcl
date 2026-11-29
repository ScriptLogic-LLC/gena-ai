include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Edge/CDN control (global — no region) — build.mdc §3.11.
locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "bunny"
  cfg    = local.common.clouds[local.cloud]
  env    = "dev"
}

# Configure your state backend; Bunny is global config.
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "bunnynet" {
      # credentials via BUNNYNET_API_KEY (or api_key)
    }
  EOT
}

terraform {
  source = "../../../../modules/bunny/pullzone-controls"
}

inputs = {
  org        = local.common.org
  env        = local.env
  origin_url = get_env("TG_BUNNY_ORIGIN_URL", "")
}