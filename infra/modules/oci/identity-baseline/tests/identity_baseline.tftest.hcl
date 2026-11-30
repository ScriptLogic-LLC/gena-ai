# Native terraform test fixtures for oci/identity-baseline (build.mdc §3.3).
# Governance compartment + deny policy + tag namespace.
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "oci" {}

variables {
  org          = "acme"
  env          = "dev"
  tenancy_ocid = "ocid1.tenancy.oc1..example"
}

run "governance_compartment_lives_under_the_tenancy" {
  command = plan
  assert {
    condition     = oci_identity_compartment.this.name == "acme-dev-controls" && oci_identity_compartment.this.compartment_id == "ocid1.tenancy.oc1..example"
    error_message = "Compartment must be <org>-<env>-controls directly under the tenancy."
  }
  assert {
    condition     = oci_identity_tag_namespace.this.name == "acme-tags"
    error_message = "Tag namespace must be <org>-tags."
  }
}

run "policy_is_pure_deny_of_destructive_operations" {
  command = plan
  assert {
    condition     = alltrue([for s in oci_identity_policy.deny_baseline.statements : startswith(s, "deny ")])
    error_message = "A deny baseline must contain only `deny` statements (never `allow`)."
  }
  assert {
    condition     = length(oci_identity_policy.deny_baseline.statements) == 4
    error_message = "Baseline denies key delete, key schedule-deletion, instance terminate and bucket delete."
  }
  assert {
    condition     = anytrue([for s in oci_identity_policy.deny_baseline.statements : strcontains(s, "ScheduleKeyDeletion")]) && anytrue([for s in oci_identity_policy.deny_baseline.statements : strcontains(s, "DeleteBucket")])
    error_message = "Key deletion and bucket deletion must be denied."
  }
}

run "tags_flow_to_every_resource" {
  command = plan
  variables {
    freeform_tags = { owner = "platform-engineering" }
  }
  assert {
    condition     = oci_identity_compartment.this.freeform_tags["owner"] == "platform-engineering" && oci_identity_policy.deny_baseline.freeform_tags["owner"] == "platform-engineering" && oci_identity_tag_namespace.this.freeform_tags["owner"] == "platform-engineering"
    error_message = "freeform_tags must be applied to compartment, policy and tag namespace."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
