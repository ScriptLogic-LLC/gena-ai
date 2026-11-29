# terraform test fixture — SCP deny baseline (build.mdc §6: terraform test =
# the opa test equivalent). Asserts the deny baseline is fail-closed.
# Run: terraform test -run TestSCPDenyBaseline

module "scp_deny" {
  source = ".."

  org         = "acme"
  env         = "prod"
  deny_actions = ["iam:*", "sts:*"]
  target_ids   = ["r-abcd1234"]
  mandatory_tags = {
    owner               = "platform-engineering"
    cost-center         = "0123"
    data-classification = "internal"
    compliance          = "soc2"
  }
}

test "scp_has_deny_actions" {
  module = module.scp_deny
  assert {
    condition     = length(module.scp_deny.policy_document) > 0
    error_message = "SCP policy document must not be empty."
  }
}

test "scp_denies_iam_actions" {
  module = module.scp_deny
  assert {
    condition     = contains(module.scp_deny.policy_document, "iam:*")
    error_message = "SCP must deny iam:* actions (fail-closed baseline)."
  }
}

test "scp_no_full_access" {
  module = module.scp_deny
  assert {
    condition     = !contains(module.scp_deny.policy_document, "FullAWSAccess")
    error_message = "SCP must not re-grant FullAWSAccess (anti-pattern, build.mdc §10)."
  }
}