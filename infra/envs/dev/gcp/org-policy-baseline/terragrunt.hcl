include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "gcp"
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
    bucket = get_env("TG_STATE_BUCKET", "acme-tfstate")
    prefix = path_relative_to_include()
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "google" {
      region = "${local.cfg.region}"
    }
    provider "google-beta" {
      region = "${local.cfg.region}"
    }
  EOT
}

terraform {
  source = "../../../../modules/gcp/org-policy-baseline"
}

inputs = {
  org    = local.common.org
  env    = local.env
  org_id = local.cfg.org_id

  # Set to your org's allowed identity domains (fail-closed list constraint).
  allowed_member_domains = []
  denied_permissions     = ["iam.googleapis.com/serviceAccounts.create", "iam.googleapis.com/serviceAccountKeys.create", "storage.googleapis.com/buckets.delete"]

  labels = local.common.mandatory_tags
}