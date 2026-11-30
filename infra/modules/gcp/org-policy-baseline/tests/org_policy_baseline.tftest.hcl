# Native terraform test fixtures for gcp/org-policy-baseline (build.mdc §3.5, §10).
# Fail-closed baseline: boolean org constraints, a domain allowlist, and an IAM deny
# policy. mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "google" {}
mock_provider "google-beta" {}

variables {
  org                    = "acme"
  env                    = "dev"
  org_id                 = "123456789012"
  allowed_member_domains = ["C0123abcd"]
}

run "boolean_constraints_are_all_enforced" {
  command = plan
  assert {
    condition = alltrue([
      one(google_org_policy_policy.disable_sa_key_creation.spec[0].rules).enforce == "TRUE",
      one(google_org_policy_policy.require_shielded_vm.spec[0].rules).enforce == "TRUE",
      one(google_org_policy_policy.uniform_bucket_level_access.spec[0].rules).enforce == "TRUE",
    ])
    error_message = "SA-key creation, shielded-VM and uniform-bucket-access constraints must all be enforced."
  }
}

run "constraints_attach_to_the_organization" {
  command = plan
  assert {
    condition     = google_org_policy_policy.disable_sa_key_creation.parent == "organizations/123456789012"
    error_message = "Org policies must attach to organizations/<org_id>."
  }
  assert {
    condition     = google_org_policy_policy.disable_sa_key_creation.name == "organizations/123456789012/policies/iam.disableServiceAccountKeyCreation"
    error_message = "Policy name must be the fully-qualified org-policy constraint path."
  }
}

run "deny_policy_blocks_public_principals_with_default_permissions" {
  command = plan
  assert {
    condition     = contains(one(google_iam_deny_policy.baseline.rules).deny_rule[0].denied_principals, "principalSet://goog/public:all")
    error_message = "Deny rule must target the public principal set (fail-closed)."
  }
  assert {
    condition     = contains(one(google_iam_deny_policy.baseline.rules).deny_rule[0].denied_permissions, "iam.googleapis.com/serviceAccountKeys.create")
    error_message = "Default deny set must include serviceAccountKeys.create (no static keys)."
  }
}

run "domain_allowlist_is_passed_through" {
  command = plan
  assert {
    condition     = contains(one(one(google_org_policy_policy.allowed_member_domains.spec[0].rules).values).allowed_values, "C0123abcd")
    error_message = "allowed_member_domains must populate the iam.allowedPolicyMemberDomains list constraint."
  }
}

run "empty_domain_allowlist_rejected" {
  command = plan
  variables {
    allowed_member_domains = []
  }
  expect_failures = [google_org_policy_policy.allowed_member_domains]
}

run "empty_denied_permissions_rejected" {
  command = plan
  variables {
    denied_permissions = []
  }
  expect_failures = [google_iam_deny_policy.baseline]
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}

run "self_guard_rejects_wrong_org" {
  command = plan
  variables {
    expected_project_id = "999999999999"
  }
  expect_failures = [terraform_data.guard]
}

run "self_guard_accepts_matching_org" {
  command = plan
  variables {
    expected_project_id = "123456789012"
  }
  assert {
    condition     = terraform_data.guard.input == "123456789012"
    error_message = "Guard must pass when org_id matches."
  }
}
