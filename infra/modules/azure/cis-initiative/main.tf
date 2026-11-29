# CIS/SOC 2 initiative and evidence export (backlog E3 / build.mdc §3.6). Imports the
# Azure built-in CIS policy set and assigns it to the subscription as evidence.

resource "azurerm_policy_set_definition" "cis" {
  name         = substr("${var.org}-${var.env}-cis", 0, 64)
  policy_type  = "BuiltIn"
  display_name = var.built_in_display_name
  description  = "CIS Microsoft Azure Foundations Benchmark initiative (backlog E3)"

  metadata = jsonencode({
    category = "CIS"
    version  = "1.0.0"
    source   = "gena-ai"
  })

  policy_definition_reference {
    reference_id         = "0"
    policy_definition_id = var.built_in_id
    parameter_values     = "{}"
    policy_group_names   = []
  }
}

resource "azurerm_subscription_policy_assignment" "cis" {
  name                 = var.assignment_name
  display_name         = "${var.org}-${var.env} CIS baseline"
  description          = "CIS baseline assignment with evidence export (backlog E3)"
  policy_definition_id = azurerm_policy_set_definition.cis.id
  subscription_id      = var.subscription_id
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
