locals {
  # infra/root.hcl supplies a bare UUID (TG_AZURE_SUBSCRIPTION_ID) but the provider
  # requires the full /subscriptions/<uuid> resource ID. Accept both.
  subscription_id = startswith(var.subscription_id, "/") ? var.subscription_id : "/subscriptions/${var.subscription_id}"
}

# Deny policy definition — deny public blob access on storage accounts (build.mdc §3.6).
resource "azurerm_policy_definition" "deny_public_blob" {
  name         = "${var.org}-${var.env}-deny-public-blob"
  policy_type  = "Custom"
  mode         = "Indexed"
  display_name = "Deny public blob access on storage accounts"
  description  = "Prevents storage accounts from allowing public blob access (fail-closed)."
  metadata     = jsonencode({ category = "Security", compliance = var.env == "prod" ? "soc2" : "dev" })

  policy_rule = <<-RULE
  {
    "if": {
      "allOf": [
        { "field": "type", "equals": "Microsoft.Storage/storageAccounts" },
        { "field": "Microsoft.Storage/storageAccounts/allowBlobPublicAccess", "equals": "true" }
      ]
    },
    "then": { "effect": "deny" }
  }
  RULE

  lifecycle {
    postcondition {
      condition     = var.env != "" && var.org != ""
      error_message = "Azure Policy definition must be scoped to an org and environment (evidence traceability, build.mdc §8)."
    }
  }
}

# Assign at subscription scope (or management group when provided — inherits down).
resource "azurerm_subscription_policy_assignment" "deny_public_blob" {
  count = var.management_group_id == "" ? 1 : 0

  name                 = "${var.org}-${var.env}-deny-public-blob"
  subscription_id      = local.subscription_id
  policy_definition_id = azurerm_policy_definition.deny_public_blob.id
  description          = "Deny public blob access (SOC 2 CC6.1)."
}

resource "azurerm_management_group" "this" {
  count = var.management_group_id != "" ? 1 : 0

  name         = var.management_group_id
  display_name = var.management_group_id
}

resource "azurerm_management_group_policy_assignment" "deny_public_blob" {
  count = var.management_group_id != "" ? 1 : 0

  # Azure caps a management-group policy assignment name at 24 characters. The
  # subscription assignment above allows 64 and keeps the longer name (renaming it
  # would force replacement). "<org>-<env>-deny-public-blob" is 25 chars for the
  # ordinary org "acme", so this path could never plan; shorten the suffix and clamp.
  name                 = substr("${var.org}-${var.env}-deny-pub-blob", 0, 24)
  management_group_id  = azurerm_management_group.this[0].id
  policy_definition_id = azurerm_policy_definition.deny_public_blob.id
  description          = "Deny public blob access (inherited, SOC 2 CC6.1)."
}

output "policy_definition_id" {
  description = "Azure Policy definition ID (evidence artifact)."
  value       = azurerm_policy_definition.deny_public_blob.id
}

output "assignment_ids" {
  description = "Assignment resource IDs."
  value = concat(
    azurerm_subscription_policy_assignment.deny_public_blob[*].id,
    azurerm_management_group_policy_assignment.deny_public_blob[*].id,
  )
}

resource "terraform_data" "guard" {
  input = var.subscription_id

  lifecycle {
    precondition {
      condition     = var.expected_subscription_id == null || var.subscription_id == var.expected_subscription_id
      error_message = "Refusing to run against a different Azure subscription (self-guarding, I1)."
    }
  }
}
