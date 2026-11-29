include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "oci"
  cfg    = local.common.clouds[local.cloud]
  env    = "dev"
}

# OCI has no first-class Terragrunt remote_state backend; configure your own
# (e.g. OCI Object Storage via a generated backend.tf). build.mdc §7.4.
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
  read_matching_rule    = get_env("TG_OCI_READ_MATCHING_RULE", "ANY { resource.compartment.id = 'ocid1.compartment.REPLACE_ME' }")
  write_matching_rule   = get_env("TG_OCI_WRITE_MATCHING_RULE", "ANY { tag.identity = 'gena-ci' }")
  enable_elevated_group = false # read-only until a human opts in (§5.1)
  freeform_tags         = local.common.mandatory_tags
}