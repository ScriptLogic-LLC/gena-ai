# Native terraform test fixtures for azure/rbac-identity — two-hat split
# (build.mdc §5.1, backlog A4): standing READ hat, opt-in JIT WRITE hat.
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "azurerm" {}
mock_provider "azuread" {}

variables {
  org             = "acme"
  env             = "dev"
  subscription_id = "00000000-0000-0000-0000-000000000000"
  github_org      = "acme"
  github_repo     = "infra"
}

run "read_hat_present_write_hat_off_by_default" {
  command = plan
  assert {
    condition     = azuread_application.read.display_name == "acme-dev-triagero"
    error_message = "Standing read identity (triagero) must always exist."
  }
  assert {
    condition     = length(azuread_application.write) == 0 && length(azuread_service_principal.write) == 0
    error_message = "Write app/SP must NOT exist when enable_elevated = false (read-default, §5.1)."
  }
  assert {
    condition     = length(azurerm_role_assignment.write) == 0
    error_message = "No write role assignment when the elevated hat is disabled."
  }
}

run "read_hat_is_reader_and_monitoring_reader_only" {
  command = plan
  assert {
    condition     = azurerm_role_assignment.read_reader.role_definition_name == "Reader" && azurerm_role_assignment.read_monitoring.role_definition_name == "Monitoring Reader"
    error_message = "Read hat must hold exactly Reader + Monitoring Reader (read-only)."
  }
  assert {
    condition     = azurerm_role_assignment.read_reader.scope == "/subscriptions/00000000-0000-0000-0000-000000000000"
    error_message = "Read roles must be scoped to the governed subscription."
  }
}

run "full_resource_id_is_not_double_prefixed" {
  command = plan
  variables {
    subscription_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
  }
  assert {
    condition     = azurerm_role_assignment.read_reader.scope == "/subscriptions/00000000-0000-0000-0000-000000000000"
    error_message = "A full /subscriptions/<uuid> ID must not become /subscriptions//subscriptions/<uuid>."
  }
}

run "federated_credential_is_keyless_and_repo_scoped" {
  command = plan
  assert {
    condition     = azuread_application_federated_identity_credential.read.subject == "repo:acme/infra:ref:refs/heads/main"
    error_message = "Trust subject must be pinned to repo:<org>/<repo>:<ref> (no glob)."
  }
  assert {
    condition     = azuread_application_federated_identity_credential.read.issuer == "https://token.actions.githubusercontent.com"
    error_message = "Issuer must be GitHub's OIDC issuer (keyless, no client secret)."
  }
}

run "elevated_opt_in_creates_write_hat_with_contributor" {
  command = plan
  variables {
    enable_elevated = true
  }
  assert {
    condition     = azuread_application.write[0].display_name == "acme-dev-apply"
    error_message = "enable_elevated = true must create the apply application."
  }
  assert {
    condition     = azurerm_role_assignment.write[0].role_definition_name == "Contributor"
    error_message = "Default elevated role must be Contributor (not Owner)."
  }
}

run "owner_role_on_write_hat_rejected" {
  command = plan
  variables {
    enable_elevated    = true
    elevated_role_name = "Owner"
  }
  expect_failures = [var.elevated_role_name]
}

run "glob_read_trust_rejected" {
  command = plan
  variables {
    read_subject_pattern = "*"
  }
  expect_failures = [var.read_subject_pattern]
}

run "glob_write_trust_rejected" {
  command = plan
  variables {
    write_subject_pattern = "ref:refs/heads/*"
  }
  expect_failures = [var.write_subject_pattern]
}

run "empty_trust_pattern_rejected" {
  command = plan
  variables {
    read_subject_pattern = ""
  }
  expect_failures = [var.read_subject_pattern]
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
    expected_subscription_id = "11111111-1111-1111-1111-111111111111"
  }
  expect_failures = [terraform_data.guard]
}

run "self_guard_accepts_matching_subscription" {
  command = plan
  variables {
    expected_subscription_id = "00000000-0000-0000-0000-000000000000"
  }
  assert {
    condition     = terraform_data.guard.input == "00000000-0000-0000-0000-000000000000"
    error_message = "Guard must pass when the subscription matches."
  }
}
