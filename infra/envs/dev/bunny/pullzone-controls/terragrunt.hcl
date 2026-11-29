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

remote_state {
  backend = "gcs"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    # BYOC state: a GCS bucket for the global edge config (Bunny has no region).
    bucket = get_env("TG_STATE_BUCKET", "acme-tfstate")
    prefix = path_relative_to_include()
  }
}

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