# Native terraform test fixtures for oci/identity-dynamic-group — two-hat split
# (build.mdc §3.3 / §5.1): standing READ dynamic group, opt-in JIT WRITE group.
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "oci" {}

variables {
  org                = "acme"
  env                = "dev"
  tenancy_ocid       = "ocid1.tenancy.oc1..example"
  read_matching_rule = "ALL {instance.compartment.id = 'ocid1.compartment.oc1..example'}"
}

run "read_hat_present_write_hat_off_by_default" {
  command = plan
  assert {
    condition     = oci_identity_dynamic_group.read.name == "acme-dev-triagero"
    error_message = "Standing read dynamic group (triagero) must always exist."
  }
  assert {
    condition     = length(oci_identity_dynamic_group.write) == 0 && length(oci_identity_policy.write) == 0
    error_message = "Write group/policy must NOT exist when enable_elevated_group = false (§5.1)."
  }
}

run "read_policy_is_read_only_baseline" {
  command = plan
  assert {
    condition     = contains(oci_identity_policy.read.statements, "allow dynamic-group acme-dev-triagero to read all-resources in tenancy")
    error_message = "Read policy baseline must grant `read all-resources in tenancy` to the read group only."
  }
  assert {
    condition     = length(oci_identity_policy.read.statements) == 1
    error_message = "With no extras the read policy must contain exactly the baseline statement."
  }
}

run "read_extras_are_appended_not_replacing_baseline" {
  command = plan
  variables {
    read_statements_extra = ["allow dynamic-group acme-dev-triagero to inspect users in tenancy"]
  }
  assert {
    condition     = length(oci_identity_policy.read.statements) == 2
    error_message = "Extras must be appended to, not replace, the baseline."
  }
}

run "elevated_opt_in_creates_write_group_and_policy" {
  command = plan
  variables {
    enable_elevated_group   = true
    write_matching_rule     = "ALL {instance.compartment.id = 'ocid1.compartment.oc1..write'}"
    write_policy_statements = ["allow dynamic-group acme-dev-apply to manage buckets in compartment id ocid1.compartment.oc1..example"]
  }
  assert {
    condition     = oci_identity_dynamic_group.write[0].name == "acme-dev-apply"
    error_message = "enable_elevated_group = true must create the apply dynamic group."
  }
  assert {
    condition     = length(oci_identity_policy.write) == 1
    error_message = "enable_elevated_group = true must create the scoped write policy."
  }
}

run "broad_manage_all_resources_rejected" {
  command = plan
  variables {
    enable_elevated_group   = true
    write_matching_rule     = "ALL {instance.compartment.id = 'ocid1.compartment.oc1..write'}"
    write_policy_statements = ["allow dynamic-group acme-dev-apply to manage all-resources in tenancy"]
  }
  expect_failures = [var.write_policy_statements]
}

run "empty_read_matching_rule_rejected" {
  command = plan
  variables {
    read_matching_rule = ""
  }
  expect_failures = [var.read_matching_rule]
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
