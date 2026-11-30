# Native terraform test fixtures for aws/alarms-baseline (F1).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
}

variables {
  org               = "acme"
  env               = "dev"
  alarm_action_arns = ["arn:aws:sns:us-east-1:123456789012:alerts"]
}

run "cpu_alarm_with_governed_defaults" {
  command = plan
  assert {
    condition     = aws_cloudwatch_metric_alarm.cpu.alarm_name == "acme-dev-cpu-high"
    error_message = "Alarm name must be <org>-<env>-cpu-high."
  }
  assert {
    condition     = aws_cloudwatch_metric_alarm.cpu.threshold == 80 && aws_cloudwatch_metric_alarm.cpu.period == 300
    error_message = "Defaults: 80% over a 300s period."
  }
  assert {
    condition     = contains(aws_cloudwatch_metric_alarm.cpu.alarm_actions, "arn:aws:sns:us-east-1:123456789012:alerts")
    error_message = "Alarm must notify the supplied destination (non-silence proof)."
  }
}

run "ok_and_insufficient_actions_can_be_disabled" {
  command = plan
  variables {
    enable_ok_actions                = false
    enable_insufficient_data_actions = false
  }
  assert {
    condition     = length(aws_cloudwatch_metric_alarm.cpu.ok_actions) == 0 && length(aws_cloudwatch_metric_alarm.cpu.insufficient_data_actions) == 0
    error_message = "Disabling the flags must clear ok/insufficient-data actions."
  }
}

run "empty_destination_rejected" {
  command = plan
  variables {
    alarm_action_arns = []
  }
  expect_failures = [var.alarm_action_arns]
}

run "period_too_short_rejected" {
  command = plan
  variables {
    period = 30
  }
  expect_failures = [var.period]
}

run "bad_treat_missing_data_rejected" {
  command = plan
  variables {
    treat_missing_data = "explode"
  }
  expect_failures = [var.treat_missing_data]
}

run "non_positive_threshold_rejected" {
  command = plan
  variables {
    threshold = 0
  }
  expect_failures = [var.threshold]
}

run "self_guard_rejects_wrong_account" {
  command = plan
  variables {
    expected_account_id = "999999999999"
  }
  expect_failures = [terraform_data.guard]
}
