# Native terraform test fixtures for azure/cost-budget (C3/C4).
# Ports of the adversarial fixture_fail_expected cases in tests/lib/run_module.sh
# to `terraform test` (mock_provider, plan-only, no cloud credentials).
# Note: azurerm consumption budgets expose no tags/labels argument, so the
# ownership contract is module-boundary + evidence output only.
# Run: terraform init -backend=false && terraform test
mock_provider "azurerm" {}

variables {
  org                   = "acme"
  env                   = "dev"
  subscription_id       = "00000000-0000-0000-0000-000000000000"
  monthly_limit         = 100
  alert_email_addresses = ["team@example.com"]
  mandatory_tags = {
    owner                 = "platform-engineering"
    "cost-center"         = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "happy_path_creates_budget" {
  command = plan
  assert {
    condition     = length(azurerm_consumption_budget_subscription.monthly) == 1
    error_message = "C3: budget must be created when all required_tags are present in mandatory_tags."
  }
}

run "missing_cost_tags_rejected" {
  command = plan
  variables {
    mandatory_tags = {}
  }
  expect_failures = [azurerm_consumption_budget_subscription.monthly]
}

run "partial_cost_tags_rejected" {
  command = plan
  variables {
    mandatory_tags = { owner = "platform-engineering" }
  }
  expect_failures = [azurerm_consumption_budget_subscription.monthly]
}

run "invalid_required_tag_rejected" {
  command = plan
  variables {
    required_tags = ["owner", "widget"]
  }
  expect_failures = [var.required_tags]
}

run "allow_unattributed_skips_budget" {
  command = plan
  variables {
    allow_unattributed = true
  }
  assert {
    condition     = length(azurerm_consumption_budget_subscription.monthly) == 0
    error_message = "C4: allow_unattributed=true must count-gate the budget off (budget_id output renders null)."
  }
}

run "self_guard_rejects_wrong_subscription" {
  command = plan
  variables {
    expected_subscription_id = "11111111-1111-1111-1111-111111111111"
  }
  expect_failures = [terraform_data.guard]
}
