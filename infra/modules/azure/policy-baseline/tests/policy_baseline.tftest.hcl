# Native terraform test fixtures for azure/policy-baseline (build.mdc §3.6).
# Deny-public-blob policy, assigned at subscription scope OR management-group scope.
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "azurerm" {}

variables {
  org             = "acme"
  env             = "dev"
  subscription_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
}

run "policy_denies_public_blob_on_storage_accounts" {
  command = plan
  assert {
    condition     = jsondecode(azurerm_policy_definition.deny_public_blob.policy_rule).then.effect == "deny"
    error_message = "Policy effect must be `deny` (fail-closed), not audit."
  }
  assert {
    condition     = strcontains(azurerm_policy_definition.deny_public_blob.policy_rule, "allowBlobPublicAccess")
    error_message = "Rule must target allowBlobPublicAccess on storage accounts."
  }
  assert {
    condition     = azurerm_policy_definition.deny_public_blob.name == "acme-dev-deny-public-blob"
    error_message = "Definition name must be <org>-<env>-deny-public-blob (drift traceability)."
  }
}

run "subscription_scope_assignment_by_default" {
  command = plan
  assert {
    condition     = length(azurerm_subscription_policy_assignment.deny_public_blob) == 1 && length(azurerm_management_group_policy_assignment.deny_public_blob) == 0
    error_message = "With no management group the policy must assign at subscription scope only."
  }
  assert {
    condition     = length(azurerm_management_group.this) == 0
    error_message = "No management group is created unless management_group_id is set."
  }
}

run "management_group_scope_replaces_subscription_scope" {
  command = plan
  variables {
    management_group_id = "platform"
  }
  assert {
    condition     = length(azurerm_management_group_policy_assignment.deny_public_blob) == 1 && length(azurerm_subscription_policy_assignment.deny_public_blob) == 0
    error_message = "A management group must switch the assignment to MG scope (inherits to children), not do both."
  }
  assert {
    condition     = azurerm_management_group.this[0].name == "platform"
    error_message = "The management group must be created with the requested id."
  }
  assert {
    condition     = length(azurerm_management_group_policy_assignment.deny_public_blob[0].name) <= 24
    error_message = "Azure caps management-group policy assignment names at 24 characters."
  }
}

run "management_group_assignment_name_is_clamped_for_long_org_names" {
  command = plan
  variables {
    org                 = "a-very-long-organisation-name"
    management_group_id = "platform"
  }
  assert {
    condition     = length(azurerm_management_group_policy_assignment.deny_public_blob[0].name) == 24
    error_message = "A long org must be clamped to 24 characters, not rejected by the provider."
  }
}

run "prod_env_is_tagged_soc2_in_metadata" {
  command = plan
  variables {
    env = "prod"
  }
  assert {
    condition     = jsondecode(azurerm_policy_definition.deny_public_blob.metadata).compliance == "soc2"
    error_message = "Prod policy metadata must carry compliance=soc2."
  }
}

# infra/root.hcl supplies a BARE UUID (TG_AZURE_SUBSCRIPTION_ID). The provider requires the
# full /subscriptions/<uuid> ID, so the module must normalise it; every other run here uses the
# full form, which is why this regression went unseen.
run "bare_uuid_from_root_hcl_is_normalised" {
  command = plan
  variables {
    subscription_id = "00000000-0000-0000-0000-000000000000"
  }
  assert {
    condition     = azurerm_subscription_policy_assignment.deny_public_blob[0].subscription_id == "/subscriptions/00000000-0000-0000-0000-000000000000"
    error_message = "A bare UUID must be expanded to /subscriptions/<uuid>."
  }
}

run "full_resource_id_is_not_double_prefixed" {
  command = plan
  assert {
    condition     = azurerm_subscription_policy_assignment.deny_public_blob[0].subscription_id == "/subscriptions/00000000-0000-0000-0000-000000000000"
    error_message = "An already-full /subscriptions/<uuid> ID must be passed through unchanged."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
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
