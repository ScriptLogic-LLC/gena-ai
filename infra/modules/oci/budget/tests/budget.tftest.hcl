# Native terraform test fixtures for oci/budget (C3/C4).
# Ports of the adversarial fixture_fail_expected cases in tests/lib/run_module.sh
# to `terraform test` (mock_provider, plan-only, no cloud credentials).
# Defined tags are NOT managed here (namespace must pre-exist) — freeform_tags
# is the C3 contract.
# Run: terraform init -backend=false && terraform test
mock_provider "oci" {}

variables {
  org                   = "acme"
  env                   = "dev"
  tenancy_ocid          = "ocid1.tenancy.oc1..example"
  monthly_limit         = 100
  alert_email_addresses = ["team@example.com"]
  freeform_tags = {
    owner                 = "platform-engineering"
    "cost-center"         = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "happy_path_creates_budget_and_alerts" {
  command = plan
  assert {
    condition     = length(oci_budget_budget.monthly) == 1
    error_message = "C3: budget must be created when all required_tags are present in freeform_tags."
  }
  assert {
    condition     = length(oci_budget_alert_rule.forecast) == 1 && length(oci_budget_alert_rule.actual) == 1
    error_message = "Budget alert rules must be created with the budget."
  }
}

run "missing_cost_tags_rejected" {
  command = plan
  variables {
    freeform_tags = {}
  }
  expect_failures = [oci_budget_budget.monthly]
}

run "partial_cost_tags_rejected" {
  command = plan
  variables {
    freeform_tags = { owner = "platform-engineering" }
  }
  expect_failures = [oci_budget_budget.monthly]
}

run "empty_alerts_rejected" {
  command = plan
  variables {
    alert_email_addresses = []
  }
  expect_failures = [oci_budget_budget.monthly]
}

run "alert_threshold_out_of_range_rejected" {
  command = plan
  variables {
    alert_threshold_percent = 101
  }
  expect_failures = [var.alert_threshold_percent]
}

run "invalid_required_tag_rejected" {
  command = plan
  variables {
    required_tags = ["owner", "widget"]
  }
  expect_failures = [var.required_tags]
}

run "allow_unattributed_skips_budget_and_alerts" {
  command = plan
  variables {
    allow_unattributed = true
  }
  assert {
    condition     = length(oci_budget_budget.monthly) == 0
    error_message = "C4: allow_unattributed=true must count-gate the budget off (budget_id output renders null)."
  }
  assert {
    condition     = length(oci_budget_alert_rule.forecast) == 0
    error_message = "C4: allow_unattributed=true must also skip alert rules."
  }
}
