# CIS/SOC 2 initiative and evidence export (backlog E3 / build.mdc §3.6). Imports the
# Azure built-in CIS policy set and assigns it to the subscription as evidence.

# Look the built-in initiative up; do not re-create it. The previous version declared
# an azurerm_policy_set_definition (policy_type "BuiltIn") whose
# policy_definition_reference pointed at a policySetDefinitions ID. That attribute
# takes a policy DEFINITION ID, and Azure does not let users create BuiltIn sets,
# so the provider rejected the module at plan time with its own defaults.
locals {
  # infra/root.hcl supplies a bare UUID (TG_AZURE_SUBSCRIPTION_ID) but the provider
  # requires the full /subscriptions/<uuid> resource ID. Accept both.
  subscription_id = startswith(var.subscription_id, "/") ? var.subscription_id : "/subscriptions/${var.subscription_id}"
}

data "azurerm_policy_set_definition" "cis" {
  name = element(split("/", var.built_in_id), length(split("/", var.built_in_id)) - 1)
}

resource "azurerm_subscription_policy_assignment" "cis" {
  name                 = var.assignment_name
  display_name         = "${var.org}-${var.env} CIS baseline"
  description          = "CIS baseline assignment with evidence export (backlog E3)"
  policy_definition_id = data.azurerm_policy_set_definition.cis.id
  subscription_id      = local.subscription_id
  enforce              = var.enforce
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
