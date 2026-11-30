# Native terraform test fixtures for tencentcloud/cam-baseline (build.mdc §3.9).
# Deny baseline for dangerous operations. mock_provider, plan-only, no credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "tencentcloud" {}

variables {
  org = "acme"
  env = "dev"
}

run "policy_is_pure_deny_of_destructive_operations" {
  command = plan
  assert {
    condition     = alltrue([for s in jsondecode(tencentcloud_cam_policy.deny_baseline.document).statement : s.effect == "deny"])
    error_message = "A deny baseline must contain only deny statements (never allow)."
  }
  assert {
    condition     = contains(jsondecode(tencentcloud_cam_policy.deny_baseline.document).statement[0].action, "cos:DeleteBucket") && contains(jsondecode(tencentcloud_cam_policy.deny_baseline.document).statement[0].action, "kms:DisableKey") && contains(jsondecode(tencentcloud_cam_policy.deny_baseline.document).statement[0].action, "cam:DeleteRole")
    error_message = "Baseline must deny bucket deletion, KMS key disable and CAM role deletion."
  }
  assert {
    condition     = jsondecode(tencentcloud_cam_policy.deny_baseline.document).statement[0].resource == ["*"]
    error_message = "Deny statement must apply to all resources."
  }
}

run "policy_name_follows_convention" {
  command = plan
  assert {
    condition     = tencentcloud_cam_policy.deny_baseline.name == "acme-dev-deny-baseline"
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
