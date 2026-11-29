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

# Configure your state backend (edge config is global; state can live in any
# cloud bucket). No first-class Terragrunt backend for Cloudflare.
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