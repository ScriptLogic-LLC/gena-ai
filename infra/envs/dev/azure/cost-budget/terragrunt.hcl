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
  EOT
}

terraform {
  source = "../../../../modules/azure/cost-budget"
}

inputs = {
  org             = local.common.org
  env             = local.env
  subscription_id = local.cfg.subscription_id
  # alert_email_addresses = ["team@example.com"]  # uncomment and replace with real addresses
  alert_email_addresses = compact(split(",", get_env("TG_AZURE_BUDGET_ALERT_EMAILS", "cloudteam@example.com")))
  mandatory_tags        = local.common.mandatory_tags

}