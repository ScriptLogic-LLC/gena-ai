# Native terraform test fixtures for aws/finops-budget (C3/C4).
# Ports of the adversarial fixture_fail_expected cases in tests/lib/run_module.sh
# to `terraform test` (mock_provider, plan-only, no cloud credentials).
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {}

variables {
  org                       = "acme"
  env                       = "dev"
  monthly_limit             = 100
  alert_email_addresses     = ["team@example.com"]
  account_id                = "123456789012"
  alert_sns_topic_arns      = []
  mandatory_tags = {
    owner               = "platform-engineering"
    "cost-center"       = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "happy_path_creates_budget_and_ce_tags" {
  command = plan
  assert {
    condition     = length(aws_budgets_budget.monthly) == 1
    error_message = "C3: budget must be created when all required_tags are present and allow_unattributed=false."
  }
  assert {
    condition     = length(aws_ce_cost_allocation_tag.cost_center) == 1
    error_message = "C4: Cost Explorer cost-center tag must be created with the budget."
  }
  assert {
    condition     = aws_ce_cost_allocation_tag.cost_center[0].tag_key == "cost-center"
    error_message = "C4: CE tag_key must be verbatim hyphenated (cost-center), not cost_center."
  }
}

run "missing_cost_tags_rejected" {
  command = plan
  variables {
    mandatory_tags = {}
  }
  expect_failures = [aws_budgets_budget.monthly]
}

run "partial_cost_tags_rejected" {
  command = plan
  variables {
    mandatory_tags = { owner = "platform-engineering" }
  }
  expect_failures = [aws_budgets_budget.monthly]
}

run "empty_alerts_rejected" {
  command = plan
  variables {
    alert_sns_topic_arns  = []
    alert_email_addresses = []
  }
  expect_failures = [aws_budgets_budget.monthly]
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
    condition     = length(aws_budgets_budget.monthly) == 0
    error_message = "C4: allow_unattributed=true must count-gate the budget off (budget_id output renders null)."
  }
  assert {
    condition     = length(aws_ce_cost_allocation_tag.cost_center) == 0
    error_message = "C4: allow_unattributed=true must also skip Cost Explorer tags."
  }
}
