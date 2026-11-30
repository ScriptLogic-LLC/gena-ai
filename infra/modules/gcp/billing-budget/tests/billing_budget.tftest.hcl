# Native terraform test fixtures for gcp/billing-budget (C3/C4).
# Ports of the adversarial fixture_fail_expected cases in tests/lib/run_module.sh
# to `terraform test` (mock_provider, plan-only, no cloud credentials).
# Run: terraform init -backend=false && terraform test
mock_provider "google" {}

variables {
  org             = "acme"
  env             = "dev"
  billing_account = "billing"
  mandatory_labels = {
    owner                 = "platform-engineering"
    "cost-center"         = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "happy_path_creates_budget" {
  command = plan
  assert {
    condition     = length(google_billing_budget.monthly) == 1
    error_message = "C3: budget must be created when all required_tags are present in mandatory_labels."
  }
}

run "missing_cost_labels_rejected" {
  command = plan
  variables {
    mandatory_labels = {}
  }
  expect_failures = [google_billing_budget.monthly]
}

run "partial_cost_labels_rejected" {
  command = plan
  variables {
    mandatory_labels = { owner = "platform-engineering" }
  }
  expect_failures = [google_billing_budget.monthly]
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
    condition     = length(google_billing_budget.monthly) == 0
    error_message = "C4: allow_unattributed=true must count-gate the budget off (budget_id output renders null)."
  }
}

run "self_guard_rejects_wrong_billing_account" {
  command = plan
  variables {
    expected_project_id = "some-other-account"
  }
  expect_failures = [terraform_data.guard]
}
