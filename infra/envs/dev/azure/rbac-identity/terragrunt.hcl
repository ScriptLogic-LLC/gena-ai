include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "azure"
  cfg    = local.common.clouds[local.cloud]
  env    = "dev"
}

remote_state {
  backend = "azurerm"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    storage_account_name = get_env("TG_STATE_STORAGE_ACCOUNT", "acmetfstate")
    container_name       = "tfstate"
    key                  = "${path_relative_to_include()}/terraform.tfstate"
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "azurerm" {
      environment = "${local.cfg.environment}"
      features {}
    }
    provider "azuread" {}
  EOT
}

terraform {
  source = "../../../../modules/azure/rbac-identity"
}

inputs = {
  org             = local.common.org
  env             = local.env
  subscription_id = local.cfg.subscription_id
  github_org      = local.common.clouds.github.org
  github_repo     = local.common.clouds.github.repo
}