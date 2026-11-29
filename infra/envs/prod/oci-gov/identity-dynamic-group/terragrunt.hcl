include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Sovereign cloud: OCI GovCloud (US Government) — build.mdc §3.4.
locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "oci-gov"
  cfg    = local.common.clouds[local.cloud]
  env    = "prod"
}

# Configure your gov-realm state backend (no first-class Terragrunt backend).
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
  source = "../../../../modules/oci/identity-dynamic-group"
}

inputs = {
  org                   = local.common.org
  env                   = local.env
  tenancy_ocid          = local.cfg.tenancy_ocid
  read_matching_rule    = get_env("TG_OCI_GOV_READ_MATCHING_RULE", "ANY { resource.compartment.id = 'ocid1.compartment.REPLACE_ME' }")
  write_matching_rule   = get_env("TG_OCI_GOV_WRITE_MATCHING_RULE", "ANY { tag.identity = 'gena-ci' }")
  enable_elevated_group = false # read-only until a human opts in (§5.1)
  freeform_tags         = merge(local.common.mandatory_tags, { "data-classification" = "restricted", "impact-level" = "5" })
}