# Native terraform test fixtures for gcp/alert-policies (F1).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "google" {}

variables {
  org                = "acme"
  env                = "dev"
  project_id         = "acme-dev-project"
  notification_email = "alerts@example.com"
}

run "cpu_policy_with_governed_defaults" {
  command = plan
  assert {
    condition     = google_monitoring_alert_policy.cpu.display_name == "acme-dev-cpu-high"
    error_message = "Policy name must be <org>-<env>-cpu-high."
  }
  assert {
    condition     = google_monitoring_alert_policy.cpu.enabled
    error_message = "Alert policy must be enabled (non-silence proof)."
  }
  assert {
    condition     = google_monitoring_notification_channel.email.type == "email"
    error_message = "Notification channel must be an email channel."
  }
}

run "empty_email_rejected" {
  command = plan
  variables {
    notification_email = ""
  }
  expect_failures = [var.notification_email]
}

run "bad_comparison_rejected" {
  command = plan
  variables {
    comparison = "GREATER"
  }
  expect_failures = [var.comparison]
}

run "empty_duration_rejected" {
  command = plan
  variables {
    duration = ""
  }
  expect_failures = [var.duration]
}

run "self_guard_rejects_wrong_project" {
  command = plan
  variables {
    expected_project_id = "some-other-project"
  }
  expect_failures = [terraform_data.guard]
}

run "self_guard_accepts_matching_project" {
  command = plan
  variables {
    expected_project_id = "acme-dev-project"
  }
  assert {
    condition     = terraform_data.guard.input == "acme-dev-project"
    error_message = "Guard must pass when project_id matches expected_project_id."
  }
}
