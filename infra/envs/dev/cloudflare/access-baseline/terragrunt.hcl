include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Edge/CDN control (global — no region) — build.mdc §3.10.
locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "cloudflare"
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
    # BYOC state: a GCS bucket for the global edge config (Cloudflare has no region).
    bucket = get_env("TG_STATE_BUCKET", "acme-tfstate")
    prefix = path_relative_to_include()
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "cloudflare" {
      # credentials via CLOUDFLARE_API_TOKEN (scoped, least privilege §3.10)
    }
  EOT
}

terraform {
  source = "../../../../modules/cloudflare/access-baseline"
}

inputs = {
  org           = local.common.org
  env           = local.env
  zone_id       = local.cfg.zone_id
  allowed_ips   = split(",", get_env("TG_CLOUDFLARE_ALLOWED_IPS", "10.0.0.0/8"))
  lockdown_urls = ["*"]
}