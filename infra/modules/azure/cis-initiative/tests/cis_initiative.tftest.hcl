# Native terraform test fixtures for azure/cis-initiative (E3).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "azurerm" {
  # The built-in initiative is looked up, not created: give the data source a
  # realistic policySetDefinitions ID so the assignment's ID validation passes.
  mock_data "azurerm_policy_set_definition" {
    defaults = {
      id = "/providers/Microsoft.Authorization/policySetDefinitions/06a78e20-9358-41c8-8148-3a9eb9052fd2"
    }
  }
}

variables {
  org             = "acme"
  env             = "dev"
  subscription_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
}

run "assigns_built_in_cis_initiative_with_enforcement" {
  command = plan
  assert {
    condition     = azurerm_subscription_policy_assignment.cis.enforce
    error_message = "CIS assignment must be enforced by default."
  }
  assert {
    condition     = endswith(azurerm_subscription_policy_assignment.cis.policy_definition_id, "06a78e20-9358-41c8-8148-3a9eb9052fd2")
    error_message = "Assignment must target the built-in CIS Foundations initiative looked up from built_in_id."
  }
  assert {
    condition     = azurerm_subscription_policy_assignment.cis.name == "cis-baseline"
    error_message = "Default assignment name must be cis-baseline."
  }
}

# infra/root.hcl supplies a BARE UUID (TG_AZURE_SUBSCRIPTION_ID). The provider requires the
# full /subscriptions/<uuid> ID, so the module must normalise it.
run "bare_uuid_from_root_hcl_is_normalised" {
  command = plan
  variables {
    subscription_id = "00000000-0000-0000-0000-000000000000"
  }
  assert {
    condition     = azurerm_subscription_policy_assignment.cis.subscription_id == "/subscriptions/00000000-0000-0000-0000-000000000000"
    error_message = "A bare UUID must be expanded to /subscriptions/<uuid>."
  }
}

run "full_resource_id_is_not_double_prefixed" {
  command = plan
  assert {
    condition     = azurerm_subscription_policy_assignment.cis.subscription_id == "/subscriptions/00000000-0000-0000-0000-000000000000"
    error_message = "An already-full /subscriptions/<uuid> ID must be passed through unchanged."
  }
}

run "audit_only_mode_supported" {
  command = plan
  variables {
    enforce = false
  }
  assert {
    condition     = !azurerm_subscription_policy_assignment.cis.enforce
    error_message = "enforce = false must produce an audit-only assignment."
  }
}

run "empty_subscription_rejected" {
  command = plan
  variables {
    subscription_id = ""
  }
  expect_failures = [var.subscription_id]
}

run "empty_built_in_id_rejected" {
  command = plan
  variables {
    built_in_id = ""
  }
  expect_failures = [var.built_in_id]
}

run "self_guard_rejects_wrong_subscription" {
  command = plan
  variables {
    expected_subscription_id = "/subscriptions/11111111-1111-1111-1111-111111111111"
  }
  expect_failures = [terraform_data.guard]
}

run "self_guard_accepts_matching_subscription" {
  command = plan
  variables {
    expected_subscription_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
  }
  assert {
    condition     = terraform_data.guard.input == "/subscriptions/00000000-0000-0000-0000-000000000000"
    error_message = "Guard must pass when the subscription matches."
  }
}
