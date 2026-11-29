include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Sovereign cloud: Azure Government — build.mdc §3.7.
locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "azure-gov"
  cfg    = local.common.clouds[local.cloud]
  env    = "prod"
}

remote_state {
  backend = "azurerm"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    storage_account_name = get_env("TG_STATE_STORAGE_ACCOUNT", "acmetfstategov")
    container_name       = "tfstate"
    key                  = "${path_relative_to_include()}/terraform.tfstate"
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "azurerm" {
      environment   = "${local.cfg.environment}"
      metadata_host = "${local.cfg.metadata_host}"
      features {}
    }
  EOT
}

terraform {
  source = "../../../../modules/azure/policy-baseline"
}

inputs = {
  org                 = local.common.org
  env                 = local.env
  subscription_id     = local.cfg.subscription_id
  management_group_id = local.cfg.management_group_id
}