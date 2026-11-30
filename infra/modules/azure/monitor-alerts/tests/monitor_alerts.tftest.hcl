# Native terraform test fixtures for azure/monitor-alerts (F1).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "azurerm" {}

variables {
  org                 = "acme"
  env                 = "dev"
  resource_group_name = "rg"
  target_resource_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/vm"
  notification_email  = "alerts@example.com"
}

run "metric_alert_with_governed_defaults" {
  command = plan
  assert {
    condition     = azurerm_monitor_metric_alert.cpu.name == "acme-dev-cpu-high"
    error_message = "Alert name must be <org>-<env>-cpu-high."
  }
  assert {
    condition     = azurerm_monitor_action_group.this.name == "acme-dev-alerts"
    error_message = "Action group must be <org>-<env>-alerts."
  }
  assert {
    condition     = one(azurerm_monitor_action_group.this.email_receiver).email_address == "alerts@example.com"
    error_message = "Action group must route to the supplied email (non-silence proof)."
  }
}

run "empty_email_rejected" {
  command = plan
  variables {
    notification_email = ""
  }
  expect_failures = [var.notification_email]
}

run "bad_operator_rejected" {
  command = plan
  variables {
    operator = "Always"
  }
  expect_failures = [var.operator]
}

run "bad_aggregation_rejected" {
  command = plan
  variables {
    aggregation = "Median"
  }
  expect_failures = [var.aggregation]
}

run "severity_out_of_range_rejected" {
  command = plan
  variables {
    severity = 9
  }
  expect_failures = [var.severity]
}

run "self_guard_accepts_matching_subscription" {
  command = plan
  variables {
    expected_subscription_id = "00000000-0000-0000-0000-000000000000"
  }
  assert {
    condition     = terraform_data.guard.input == var.target_resource_id
    error_message = "Guard must pass when the target resource lives in the expected subscription."
  }
}

run "self_guard_rejects_wrong_subscription" {
  command = plan
  variables {
    expected_subscription_id = "11111111-1111-1111-1111-111111111111"
  }
  expect_failures = [terraform_data.guard]
}
