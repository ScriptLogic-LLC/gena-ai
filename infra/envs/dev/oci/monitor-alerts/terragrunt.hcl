include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "oci"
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
    bucket                      = get_env("TG_STATE_BUCKET", "acme-tfstate")
    key                         = "${path_relative_to_include()}/terraform.tfstate"
    endpoint                    = get_env("TG_STATE_ENDPOINT", "")
    region                      = local.cfg.region
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_metadata_api_check     = true
    force_path_style            = true
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "oci" {
      region           = "${local.cfg.region}"
      tenancy_ocid     = "${local.cfg.tenancy_ocid}"
      user_ocid        = "${local.cfg.user_ocid}"
      fingerprint      = "${local.cfg.fingerprint}"
      private_key_path = "${local.cfg.private_key_path}"
    }
  EOT
}

terraform {
  source = "../../../../modules/oci/monitor-alerts"
}

inputs = {
  org                   = local.common.org
  env                   = local.env
  tenancy_ocid          = local.cfg.tenancy_ocid
  metric_compartment_id = get_env("TG_OCI_METRIC_COMPARTMENT_OCID", local.cfg.tenancy_ocid)
  destination_ocid      = get_env("TG_OCI_ALARM_DESTINATION_OCID", "")
  freeform_tags         = local.common.mandatory_tags
}
