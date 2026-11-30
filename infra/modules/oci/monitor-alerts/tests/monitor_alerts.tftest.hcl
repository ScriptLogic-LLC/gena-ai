# Native terraform test fixtures for oci/monitor-alerts (F1).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "oci" {}

variables {
  org                   = "acme"
  env                   = "dev"
  tenancy_ocid          = "ocid1.tenancy.oc1..example"
  metric_compartment_id = "ocid1.compartment.oc1..example"
  destination_ocid      = "ocid1.onstopic.oc1..example"
}

run "cpu_alarm_with_governed_defaults" {
  command = plan
  assert {
    condition     = oci_monitoring_alarm.cpu.display_name == "acme-dev-cpu-high"
    error_message = "Alarm name must be <org>-<env>-cpu-high."
  }
  assert {
    condition     = oci_monitoring_alarm.cpu.is_enabled && oci_monitoring_alarm.cpu.severity == "CRITICAL"
    error_message = "Alarm must be enabled and CRITICAL by default."
  }
  assert {
    condition     = contains(oci_monitoring_alarm.cpu.destinations, "ocid1.onstopic.oc1..example")
    error_message = "Alarm must notify the supplied destination (non-silence proof)."
  }
}

run "empty_query_rejected" {
  command = plan
  variables {
    query = ""
  }
  expect_failures = [var.query]
}

run "bad_severity_rejected" {
  command = plan
  variables {
    severity = "MAJOR"
  }
  expect_failures = [var.severity]
}

run "empty_resolution_rejected" {
  command = plan
  variables {
    resolution = ""
  }
  expect_failures = [var.resolution]
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
