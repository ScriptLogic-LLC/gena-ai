# Native terraform test fixtures for alicloud/ram-baseline (build.mdc §3.8).
# Deny baseline for dangerous operations. mock_provider, plan-only, no credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "alicloud" {}

variables {
  org = "acme"
  env = "dev"
}

run "policy_is_pure_deny_of_destructive_operations" {
  command = plan
  assert {
    condition     = alltrue([for s in jsondecode(alicloud_ram_policy.deny_baseline.policy_document).Statement : s.Effect == "Deny"])
    error_message = "A deny baseline must contain only Deny statements (never an Allow)."
  }
  assert {
    condition     = contains([for s in jsondecode(alicloud_ram_policy.deny_baseline.policy_document).Statement : s.Action], "oss:DeleteBucket") && contains([for s in jsondecode(alicloud_ram_policy.deny_baseline.policy_document).Statement : s.Action], "kms:ScheduleKeyDeletion") && contains([for s in jsondecode(alicloud_ram_policy.deny_baseline.policy_document).Statement : s.Action], "ram:DeleteRole")
    error_message = "Baseline must deny bucket deletion, KMS key deletion and RAM role deletion."
  }
  assert {
    condition     = alltrue([for s in jsondecode(alicloud_ram_policy.deny_baseline.policy_document).Statement : s.Resource == "*"])
    error_message = "Deny statements must apply to all resources."
  }
}

run "policy_name_follows_convention" {
  command = plan
  assert {
    condition     = alicloud_ram_policy.deny_baseline.policy_name == "acme-dev-deny-baseline"
    error_message = "Policy name must be <org>-<env>-deny-baseline (drift traceability)."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
